
;; title: StockholderChain
;; version: 1.0.0
;; summary: Digital proxy voting platform for annual meetings and corporate resolutions
;; description: A smart contract enabling shareholders to vote on corporate proposals
;;              with proxy delegation capabilities for annual meetings and resolutions

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-INVALID-SHARES (err u104))
(define-constant ERR-PROPOSAL-ACTIVE (err u105))
(define-constant ERR-INVALID-PROXY (err u106))
(define-constant ERR-SELF-PROXY (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var proposal-counter uint u0)
(define-data-var company-name (string-ascii 50) "")

;; Data maps

;; Shareholder registry: maps address to number of shares
(define-map shareholders
  principal
  {
    shares: uint,
    registered-at: uint
  }
)

;; Proxy delegation: maps shareholder to their designated proxy
(define-map proxy-delegations
  principal
  {
    proxy: principal,
    delegated-at: uint
  }
)

;; Proposal details
(define-map proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-height: uint,
    end-height: uint,
    votes-for: uint,
    votes-against: uint,
    votes-abstain: uint,
    total-shares-voted: uint,
    executed: bool
  }
)

;; Individual votes: maps (proposal-id, voter) to vote details
(define-map votes
  {proposal-id: uint, voter: principal}
  {
    vote-type: (string-ascii 10), ;; "for", "against", "abstain"
    shares-voted: uint,
    voted-at: uint,
    is-proxy-vote: bool
  }
)

;; Public functions

;; Initialize the contract with company name
(define-public (initialize-company (name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set company-name name)
    (ok true)
  )
)

;; Register a shareholder with their number of shares
(define-public (register-shareholder (shareholder principal) (shares uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> shares u0) ERR-INVALID-SHARES)
    (map-set shareholders shareholder {
      shares: shares,
      registered-at: block-height
    })
    (ok true)
  )
)

;; Update shareholder shares
(define-public (update-shares (shareholder principal) (new-shares uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> new-shares u0) ERR-INVALID-SHARES)
    (let ((current-data (unwrap! (map-get? shareholders shareholder) ERR-UNAUTHORIZED)))
      (map-set shareholders shareholder {
        shares: new-shares,
        registered-at: (get registered-at current-data)
      })
      (ok true)
    )
  )
)

;; Delegate voting power to a proxy
(define-public (delegate-to-proxy (proxy principal))
  (begin
    (asserts! (not (is-eq tx-sender proxy)) ERR-SELF-PROXY)
    (asserts! (is-some (map-get? shareholders tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? shareholders proxy)) ERR-INVALID-PROXY)
    (map-set proxy-delegations tx-sender {
      proxy: proxy,
      delegated-at: block-height
    })
    (ok true)
  )
)

;; Revoke proxy delegation
(define-public (revoke-proxy-delegation)
  (begin
    (asserts! (is-some (map-get? shareholders tx-sender)) ERR-UNAUTHORIZED)
    (map-delete proxy-delegations tx-sender)
    (ok true)
  )
)

;; Create a new proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (voting-period uint))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    (asserts! (is-some (map-get? shareholders tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (> voting-period u0) ERR-INVALID-SHARES)
    (map-set proposals proposal-id {
      title: title,
      description: description,
      proposer: tx-sender,
      start-height: block-height,
      end-height: (+ block-height voting-period),
      votes-for: u0,
      votes-against: u0,
      votes-abstain: u0,
      total-shares-voted: u0,
      executed: false
    })
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-type (string-ascii 10)))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (voter-shares (get-voting-power tx-sender))
    (current-height block-height)
  )
    (asserts! (> voter-shares u0) ERR-UNAUTHORIZED)
    (asserts! (<= current-height (get end-height proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
      vote-type: vote-type,
      shares-voted: voter-shares,
      voted-at: current-height,
      is-proxy-vote: false
    })

    ;; Update proposal vote counts
    (update-proposal-votes proposal-id vote-type voter-shares)
  )
)

;; Cast a proxy vote on behalf of a delegator
(define-public (cast-proxy-vote (proposal-id uint) (delegator principal) (vote-type (string-ascii 10)))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (delegation (unwrap! (map-get? proxy-delegations delegator) ERR-UNAUTHORIZED))
    (delegator-shares (unwrap! (map-get? shareholders delegator) ERR-UNAUTHORIZED))
    (current-height block-height)
  )
    (asserts! (is-eq (get proxy delegation) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (<= current-height (get end-height proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: delegator})) ERR-ALREADY-VOTED)

    ;; Record the proxy vote
    (map-set votes {proposal-id: proposal-id, voter: delegator} {
      vote-type: vote-type,
      shares-voted: (get shares delegator-shares),
      voted-at: current-height,
      is-proxy-vote: true
    })

    ;; Update proposal vote counts
    (update-proposal-votes proposal-id vote-type (get shares delegator-shares))
  )
)

;; Read-only functions

;; Get shareholder information
(define-read-only (get-shareholder (address principal))
  (map-get? shareholders address)
)

;; Get proxy delegation information
(define-read-only (get-proxy-delegation (address principal))
  (map-get? proxy-delegations address)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get voting power (includes own shares, excludes delegated shares if proxy exists)
(define-read-only (get-voting-power (address principal))
  (match (map-get? shareholders address)
    shareholder-data
      (match (map-get? proxy-delegations address)
        delegation u0  ;; If delegated to someone else, no voting power
        (get shares shareholder-data) ;; If no delegation, full voting power
      )
    u0 ;; Not a shareholder
  )
)

;; Get total voting power for a proxy (includes delegated shares)
(define-read-only (get-proxy-voting-power (proxy-address principal))
  (let ((own-power (get-voting-power proxy-address)))
    ;; In a real implementation, you'd need to iterate through all delegations
    ;; For now, just return own voting power
    own-power
  )
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

;; Get company name
(define-read-only (get-company-name)
  (var-get company-name)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (and
        (<= (get start-height proposal) block-height)
        (>= (get end-height proposal) block-height)
      )
    false
  )
)

;; Private functions

;; Update proposal vote counts based on vote type
(define-private (update-proposal-votes (proposal-id uint) (vote-type (string-ascii 10)) (shares uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND)))
    (if (is-eq vote-type "for")
      (map-set proposals proposal-id (merge proposal {
        votes-for: (+ (get votes-for proposal) shares),
        total-shares-voted: (+ (get total-shares-voted proposal) shares)
      }))
      (if (is-eq vote-type "against")
        (map-set proposals proposal-id (merge proposal {
          votes-against: (+ (get votes-against proposal) shares),
          total-shares-voted: (+ (get total-shares-voted proposal) shares)
        }))
        (map-set proposals proposal-id (merge proposal {
          votes-abstain: (+ (get votes-abstain proposal) shares),
          total-shares-voted: (+ (get total-shares-voted proposal) shares)
        }))
      )
    )
    (ok true)
  )
)
