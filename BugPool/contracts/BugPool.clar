;; BugPool Smart Contract
;; A decentralized bug bounty pool system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-not-approved (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var pool-balance uint u0)
(define-data-var total-contributors uint u0)
(define-data-var total-bugs-reported uint u0)
(define-data-var total-bugs-resolved uint u0)
(define-data-var bug-id-nonce uint u0)

;; Data Maps
(define-map contributors principal uint)

(define-map bug-reports
  uint
  {
    reporter: principal,
    title: (string-ascii 100),
    severity: (string-ascii 20),
    reward-amount: uint,
    status: (string-ascii 20),
    submitted-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map bug-approvals
  uint
  {
    approved: bool,
    approved-by: (optional principal),
    approved-at: (optional uint)
  }
)

;; Read-only functions
(define-read-only (get-pool-balance)
  (ok (var-get pool-balance))
)

(define-read-only (get-contributor-amount (contributor principal))
  (ok (default-to u0 (map-get? contributors contributor)))
)

(define-read-only (get-total-contributors)
  (ok (var-get total-contributors))
)

(define-read-only (get-total-bugs-reported)
  (ok (var-get total-bugs-reported))
)

(define-read-only (get-total-bugs-resolved)
  (ok (var-get total-bugs-resolved))
)

(define-read-only (get-bug-report (bug-id uint))
  (ok (map-get? bug-reports bug-id))
)

(define-read-only (get-bug-approval (bug-id uint))
  (ok (map-get? bug-approvals bug-id))
)

(define-read-only (is-contract-owner (address principal))
  (ok (is-eq address contract-owner))
)

;; Public functions

;; Contribute to the bug bounty pool
(define-public (contribute (amount uint))
  (let
    (
      (contributor-current (default-to u0 (map-get? contributors tx-sender)))
      (is-new-contributor (is-eq contributor-current u0))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from sender to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update contributor amount
    (map-set contributors tx-sender (+ contributor-current amount))
    
    ;; Update pool balance
    (var-set pool-balance (+ (var-get pool-balance) amount))
    
    ;; Increment total contributors if new
    (if is-new-contributor
      (var-set total-contributors (+ (var-get total-contributors) u1))
      true
    )
    
    (ok amount)
  )
)

;; Submit a bug report
(define-public (submit-bug-report 
  (title (string-ascii 100)) 
  (severity (string-ascii 20))
  (reward-amount uint))
  (let
    (
      (new-bug-id (+ (var-get bug-id-nonce) u1))
    )
    (asserts! (> reward-amount u0) err-invalid-amount)
    (asserts! (<= reward-amount (var-get pool-balance)) err-insufficient-balance)
    
    ;; Create bug report
    (map-set bug-reports new-bug-id
      {
        reporter: tx-sender,
        title: title,
        severity: severity,
        reward-amount: reward-amount,
        status: "pending",
        submitted-at: stacks-block-height,
        resolved-at: none
      }
    )
    
    ;; Initialize approval status
    (map-set bug-approvals new-bug-id
      {
        approved: false,
        approved-by: none,
        approved-at: none
      }
    )
    
    ;; Update counters
    (var-set bug-id-nonce new-bug-id)
    (var-set total-bugs-reported (+ (var-get total-bugs-reported) u1))
    
    (ok new-bug-id)
  )
)

;; Approve a bug report (owner only)
(define-public (approve-bug-report (bug-id uint))
  (let
    (
      (bug (unwrap! (map-get? bug-reports bug-id) err-not-found))
      (approval (unwrap! (map-get? bug-approvals bug-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get approved approval) false) err-already-claimed)
    (asserts! (is-eq (get status bug) "pending") err-already-claimed)
    
    ;; Update approval status
    (map-set bug-approvals bug-id
      {
        approved: true,
        approved-by: (some tx-sender),
        approved-at: (some stacks-block-height)
      }
    )
    
    ;; Update bug status
    (map-set bug-reports bug-id
      (merge bug { status: "approved" })
    )
    
    (ok true)
  )
)

;; Claim reward for approved bug
(define-public (claim-reward (bug-id uint))
  (let
    (
      (bug (unwrap! (map-get? bug-reports bug-id) err-not-found))
      (approval (unwrap! (map-get? bug-approvals bug-id) err-not-found))
      (reward (get reward-amount bug))
    )
    (asserts! (is-eq tx-sender (get reporter bug)) err-unauthorized)
    (asserts! (get approved approval) err-not-approved)
    (asserts! (is-eq (get status bug) "approved") err-not-approved)
    (asserts! (>= (var-get pool-balance) reward) err-insufficient-balance)
    
    ;; Transfer reward to reporter
    (try! (as-contract (stx-transfer? reward tx-sender (get reporter bug))))
    
    ;; Update pool balance
    (var-set pool-balance (- (var-get pool-balance) reward))
    
    ;; Update bug status
    (map-set bug-reports bug-id
      (merge bug { 
        status: "resolved",
        resolved-at: (some stacks-block-height)
      })
    )
    
    ;; Update resolved counter
    (var-set total-bugs-resolved (+ (var-get total-bugs-resolved) u1))
    
    (ok reward)
  )
)

;; Reject a bug report (owner only)
(define-public (reject-bug-report (bug-id uint))
  (let
    (
      (bug (unwrap! (map-get? bug-reports bug-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status bug) "pending") err-already-claimed)
    
    ;; Update bug status
    (map-set bug-reports bug-id
      (merge bug { status: "rejected" })
    )
    
    (ok true)
  )
)

;; Withdraw contribution (only unclaimed funds)
(define-public (withdraw-contribution (amount uint))
  (let
    (
      (contributor-balance (default-to u0 (map-get? contributors tx-sender)))
      (sender tx-sender)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= contributor-balance amount) err-insufficient-balance)
    (asserts! (>= (var-get pool-balance) amount) err-insufficient-balance)
    
    ;; Transfer STX back to contributor
    (try! (as-contract (stx-transfer? amount tx-sender sender)))
    
    ;; Update contributor balance
    (map-set contributors sender (- contributor-balance amount))
    
    ;; Update pool balance
    (var-set pool-balance (- (var-get pool-balance) amount))
    
    (ok amount)
  )
)