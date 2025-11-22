;; title: contribution-cycle-manager
;; version: 1.0.0
;; summary: Manages thrift contribution cycles, member registration, payouts, loans, and credit scoring
;; description: Core contract for digitalized rotating savings and credit association (ROSCA) system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-CYCLE-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-CONTRIBUTED (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-CYCLE-ALREADY-ACTIVE (err u106))
(define-constant ERR-INSUFFICIENT-BALANCE (err u107))
(define-constant ERR-LOAN-NOT-FOUND (err u108))
(define-constant ERR-ALREADY-VOTED (err u109))
(define-constant ERR-INVALID-BENEFICIARY (err u110))
(define-constant ERR-PAYOUT-ALREADY-CLAIMED (err u111))
(define-constant ERR-NOT-BENEFICIARY (err u112))

(define-constant PENALTY-RATE u5) ;; 5% penalty rate
(define-constant LOAN-INTEREST-RATE u10) ;; 10% interest rate
(define-constant MIN-CREDIT-SCORE u50)

;; Data Variables
(define-data-var cycle-counter uint u0)
(define-data-var member-counter uint u0)
(define-data-var loan-counter uint u0)
(define-data-var current-cycle-id uint u0)
(define-data-var cycle-active bool false)

;; Data Maps

;; Member data structure
(define-map members
  principal
  {
    member-id: uint,
    credit-score: uint,
    total-contributions: uint,
    missed-contributions: uint,
    active-loans: uint,
    joined-at: uint,
    is-active: bool
  }
)

;; Contribution cycle data
(define-map cycles
  uint ;; cycle-id
  {
    contribution-amount: uint,
    start-block: uint,
    end-block: uint,
    total-members: uint,
    total-collected: uint,
    current-beneficiary: (optional principal),
    beneficiary-index: uint,
    is-active: bool
  }
)

;; Track member contributions per cycle
(define-map cycle-contributions
  { cycle-id: uint, member: principal }
  {
    amount: uint,
    contributed-at: uint,
    has-contributed: bool
  }
)

;; Payout tracking
(define-map payouts
  { cycle-id: uint, beneficiary: principal }
  {
    amount: uint,
    claimed: bool,
    claimed-at: (optional uint)
  }
)

;; Loan requests
(define-map loans
  uint ;; loan-id
  {
    borrower: principal,
    amount: uint,
    interest: uint,
    repaid-amount: uint,
    requested-at: uint,
    approved: bool,
    votes-for: uint,
    votes-against: uint,
    is-repaid: bool
  }
)

;; Loan voting tracking
(define-map loan-votes
  { loan-id: uint, voter: principal }
  bool
)

;; Penalty tracking
(define-map penalties
  { cycle-id: uint, member: principal }
  uint
)

;; Public Functions

;; Register as a member
(define-public (register-member)
  (let
    (
      (sender tx-sender)
      (current-members (var-get member-counter))
    )
    (asserts! (is-none (map-get? members sender)) ERR-ALREADY-MEMBER)
    (map-set members sender {
      member-id: (+ current-members u1),
      credit-score: u100,
      total-contributions: u0,
      missed-contributions: u0,
      active-loans: u0,
      joined-at: stacks-block-height,
      is-active: true
    })
    (var-set member-counter (+ current-members u1))
    (ok true)
  )
)

;; Initialize a new contribution cycle (owner only)
(define-public (start-cycle (contribution-amount uint) (duration uint))
  (let
    (
      (new-cycle-id (+ (var-get cycle-counter) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (var-get cycle-active)) ERR-CYCLE-ALREADY-ACTIVE)
    (asserts! (> contribution-amount u0) ERR-INVALID-AMOUNT)
    
    (map-set cycles new-cycle-id {
      contribution-amount: contribution-amount,
      start-block: start-block,
      end-block: end-block,
      total-members: (var-get member-counter),
      total-collected: u0,
      current-beneficiary: none,
      beneficiary-index: u0,
      is-active: true
    })
    
    (var-set cycle-counter new-cycle-id)
    (var-set current-cycle-id new-cycle-id)
    (var-set cycle-active true)
    (ok new-cycle-id)
  )
)

;; Make a contribution to the current cycle
(define-public (contribute)
  (let
    (
      (sender tx-sender)
      (cycle-id (var-get current-cycle-id))
      (member-info (unwrap! (map-get? members sender) ERR-NOT-MEMBER))
      (cycle-info (unwrap! (map-get? cycles cycle-id) ERR-CYCLE-NOT-ACTIVE))
      (contribution-key { cycle-id: cycle-id, member: sender })
      (already-contributed (default-to false (get has-contributed (map-get? cycle-contributions contribution-key))))
    )
    (asserts! (var-get cycle-active) ERR-CYCLE-NOT-ACTIVE)
    (asserts! (not already-contributed) ERR-ALREADY-CONTRIBUTED)
    (asserts! (get is-active member-info) ERR-NOT-MEMBER)
    
    ;; Record contribution
    (map-set cycle-contributions contribution-key {
      amount: (get contribution-amount cycle-info),
      contributed-at: stacks-block-height,
      has-contributed: true
    })
    
    ;; Update member stats
    (map-set members sender (merge member-info {
      total-contributions: (+ (get total-contributions member-info) (get contribution-amount cycle-info)),
      credit-score: (+ (get credit-score member-info) u5)
    }))
    
    ;; Update cycle total
    (map-set cycles cycle-id (merge cycle-info {
      total-collected: (+ (get total-collected cycle-info) (get contribution-amount cycle-info))
    }))
    
    (ok true)
  )
)

;; Request a loan
(define-public (request-loan (amount uint))
  (let
    (
      (sender tx-sender)
      (member-info (unwrap! (map-get? members sender) ERR-NOT-MEMBER))
      (new-loan-id (+ (var-get loan-counter) u1))
      (interest-amount (/ (* amount LOAN-INTEREST-RATE) u100))
    )
    (asserts! (>= (get credit-score member-info) MIN-CREDIT-SCORE) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (get is-active member-info) ERR-NOT-MEMBER)
    
    (map-set loans new-loan-id {
      borrower: sender,
      amount: amount,
      interest: interest-amount,
      repaid-amount: u0,
      requested-at: stacks-block-height,
      approved: false,
      votes-for: u0,
      votes-against: u0,
      is-repaid: false
    })
    
    (var-set loan-counter new-loan-id)
    (ok new-loan-id)
  )
)

;; Vote on a loan request
(define-public (vote-on-loan (loan-id uint) (approve bool))
  (let
    (
      (sender tx-sender)
      (member-info (unwrap! (map-get? members sender) ERR-NOT-MEMBER))
      (loan-info (unwrap! (map-get? loans loan-id) ERR-LOAN-NOT-FOUND))
      (vote-key { loan-id: loan-id, voter: sender })
    )
    (asserts! (is-none (map-get? loan-votes vote-key)) ERR-ALREADY-VOTED)
    (asserts! (get is-active member-info) ERR-NOT-MEMBER)
    (asserts! (not (get approved loan-info)) ERR-NOT-AUTHORIZED)
    
    (map-set loan-votes vote-key true)
    
    (if approve
      (map-set loans loan-id (merge loan-info {
        votes-for: (+ (get votes-for loan-info) u1)
      }))
      (map-set loans loan-id (merge loan-info {
        votes-against: (+ (get votes-against loan-info) u1)
      }))
    )
    
    (ok true)
  )
)

;; Claim payout as beneficiary
(define-public (claim-payout (cycle-id uint))
  (let
    (
      (sender tx-sender)
      (payout-key { cycle-id: cycle-id, beneficiary: sender })
      (payout-info (unwrap! (map-get? payouts payout-key) ERR-NOT-BENEFICIARY))
    )
    (asserts! (not (get claimed payout-info)) ERR-PAYOUT-ALREADY-CLAIMED)
    
    (map-set payouts payout-key (merge payout-info {
      claimed: true,
      claimed-at: (some stacks-block-height)
    }))
    
    (ok (get amount payout-info))
  )
)

;; Apply penalty for missed contribution
(define-public (apply-penalty (member principal) (cycle-id uint))
  (let
    (
      (member-info (unwrap! (map-get? members member) ERR-NOT-MEMBER))
      (cycle-info (unwrap! (map-get? cycles cycle-id) ERR-CYCLE-NOT-ACTIVE))
      (contribution-key { cycle-id: cycle-id, member: member })
      (has-contributed (default-to false (get has-contributed (map-get? cycle-contributions contribution-key))))
      (penalty-amount (/ (* (get contribution-amount cycle-info) PENALTY-RATE) u100))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not has-contributed) ERR-NOT-AUTHORIZED)
    
    (map-set penalties { cycle-id: cycle-id, member: member } penalty-amount)
    
    (map-set members member (merge member-info {
      missed-contributions: (+ (get missed-contributions member-info) u1),
      credit-score: (if (> (get credit-score member-info) u10)
                      (- (get credit-score member-info) u10)
                      u0)
    }))
    
    (ok penalty-amount)
  )
)

;; Read-Only Functions

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-cycle-info (cycle-id uint))
  (map-get? cycles cycle-id)
)

(define-read-only (get-contribution-status (cycle-id uint) (member principal))
  (map-get? cycle-contributions { cycle-id: cycle-id, member: member })
)

(define-read-only (get-loan-info (loan-id uint))
  (map-get? loans loan-id)
)

(define-read-only (get-payout-info (cycle-id uint) (beneficiary principal))
  (map-get? payouts { cycle-id: cycle-id, beneficiary: beneficiary })
)

(define-read-only (get-penalty (cycle-id uint) (member principal))
  (default-to u0 (map-get? penalties { cycle-id: cycle-id, member: member }))
)

(define-read-only (get-current-cycle-id)
  (ok (var-get current-cycle-id))
)

(define-read-only (is-cycle-active)
  (ok (var-get cycle-active))
)

(define-read-only (get-total-members)
  (ok (var-get member-counter))
)

