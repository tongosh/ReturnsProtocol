;; title: ReturnsProtocol
;; version: 1.0.0
;; summary: Capital distribution framework governed by token holders
;; description: A decentralized protocol that allows token holders to govern
;; capital distributions through a proposal and voting mechanism.

;; traits
;;

;; token definitions
;; Governance token for voting rights
(define-fungible-token governance-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-proposal-not-passed (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-proposal-already-executed (err u108))
(define-constant err-invalid-proposal (err u109))
(define-constant err-distribution-failed (err u110))

;; Voting parameters
(define-constant voting-period u1440) ;; blocks (~10 days)
(define-constant quorum-threshold u20) ;; 20% of total supply
(define-constant approval-threshold u51) ;; 51% of votes cast

;; data vars
;;
(define-data-var total-capital uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var protocol-active bool true)

;; data maps
;;
;; Capital balances held by the protocol
(define-map capital-reserves principal uint)

;; Proposals for capital distribution
(define-map proposals
  uint
  {
    proposer: principal,
    recipient: principal,
    amount: uint,
    description: (string-utf8 256),
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool
  }
)

;; Track who voted on which proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, amount: uint }
)

;; Governance token balances
(define-map token-balances principal uint)

;; public functions
;;

;; Initialize governance tokens for founding members
(define-public (initialize-governance (recipients (list 10 { recipient: principal, amount: uint })))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (fold distribute-initial-tokens recipients u0))
  )
)

;; Deposit capital into the protocol
(define-public (deposit-capital (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (var-get protocol-active) err-not-authorized)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update capital reserves
    (map-set capital-reserves
      tx-sender
      (+ (default-to u0 (map-get? capital-reserves tx-sender)) amount)
    )

    ;; Update total capital
    (var-set total-capital (+ (var-get total-capital) amount))

    (ok amount)
  )
)

;; Withdraw capital (only by depositor)
(define-public (withdraw-capital (amount uint))
  (let
    (
      (balance (default-to u0 (map-get? capital-reserves tx-sender)))
    )
    (asserts! (>= balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Update reserves
    (map-set capital-reserves tx-sender (- balance amount))

    ;; Update total capital
    (var-set total-capital (- (var-get total-capital) amount))

    ;; Transfer STX back to sender
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

    (ok amount)
  )
)

;; Create a distribution proposal
(define-public (create-proposal (recipient principal) (amount uint) (description (string-utf8 256)))
  (let
    (
      (proposal-id (+ (var-get proposal-nonce) u1))
      (proposer-balance (ft-get-balance governance-token tx-sender))
    )
    (asserts! (> proposer-balance u0) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (var-get total-capital)) err-insufficient-balance)
    (asserts! (var-get protocol-active) err-not-authorized)

    ;; Create proposal
    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        recipient: recipient,
        amount: amount,
        description: description,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height voting-period),
        yes-votes: u0,
        no-votes: u0,
        executed: false
      }
    )

    ;; Increment nonce
    (var-set proposal-nonce proposal-id)

    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voter-balance (ft-get-balance governance-token tx-sender))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (> voter-balance u0) err-not-authorized)
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, amount: voter-balance }
    )

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal
        {
          yes-votes: (if vote-yes (+ (get yes-votes proposal) voter-balance) (get yes-votes proposal)),
          no-votes: (if vote-yes (get no-votes proposal) (+ (get no-votes proposal) voter-balance))
        }
      )
    )

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (total-supply (ft-get-supply governance-token))
    )
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)

    ;; Check quorum: total votes >= quorum threshold
    (asserts! (>= (* total-votes u100) (* total-supply quorum-threshold)) err-proposal-not-passed)

    ;; Check approval: yes votes > approval threshold of votes cast
    (asserts! (> (* (get yes-votes proposal) u100) (* total-votes approval-threshold)) err-proposal-not-passed)

    ;; Check sufficient capital
    (asserts! (>= (var-get total-capital) (get amount proposal)) err-insufficient-balance)

    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal { executed: true }))

    ;; Execute distribution
    (var-set total-capital (- (var-get total-capital) (get amount proposal)))

    ;; Transfer funds to recipient
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

    (ok true)
  )
)

;; Transfer governance tokens
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? governance-token amount sender recipient))
    (ok true)
  )
)

;; Mint new governance tokens (owner only)
(define-public (mint-tokens (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-mint? governance-token amount recipient))
    (ok true)
  )
)

;; Emergency pause (owner only)
(define-public (set-protocol-active (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set protocol-active active)
    (ok true)
  )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get capital reserve balance
(define-read-only (get-capital-balance (account principal))
  (default-to u0 (map-get? capital-reserves account))
)

;; Get total capital in protocol
(define-read-only (get-total-capital)
  (ok (var-get total-capital))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
  (ok (var-get proposal-nonce))
)

;; Get governance token balance
(define-read-only (get-token-balance (account principal))
  (ok (ft-get-balance governance-token account))
)

;; Get total governance token supply
(define-read-only (get-token-supply)
  (ok (ft-get-supply governance-token))
)

;; Check if proposal has passed
(define-read-only (check-proposal-status (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (total-supply (ft-get-supply governance-token))
    )
    (ok {
      quorum-met: (>= (* total-votes u100) (* total-supply quorum-threshold)),
      approved: (> (* (get yes-votes proposal) u100) (* total-votes approval-threshold)),
      expired: (> stacks-block-height (get end-block proposal)),
      executed: (get executed proposal)
    })
  )
)

;; Get protocol active status
(define-read-only (get-protocol-status)
  (ok (var-get protocol-active))
)

;; private functions
;;

;; Helper function to distribute initial governance tokens
(define-private (distribute-initial-tokens (entry { recipient: principal, amount: uint }) (previous uint))
  (begin
    (unwrap-panic (ft-mint? governance-token (get amount entry) (get recipient entry)))
    (+ previous (get amount entry))
  )
)
