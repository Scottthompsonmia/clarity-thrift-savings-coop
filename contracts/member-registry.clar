;; title: member-registry
;; version: 1.0.0
;; summary: Helper contract for member profile management and verification
;; description: Manages extended member profiles, KYC data, and identity verification

;; Constants
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-MEMBER-NOT-FOUND (err u201))
(define-constant ERR-INVALID-DATA (err u202))
(define-constant ERR-ALREADY-VERIFIED (err u203))
(define-constant ERR-NOT-VERIFIED (err u204))
(define-constant ERR-PROFILE-EXISTS (err u205))
(define-constant ERR-INVALID-STATUS (err u206))

(define-constant STATUS-PENDING u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-SUSPENDED u2)
(define-constant STATUS-BANNED u3)

;; Data Variables
(define-data-var profile-counter uint u0)
(define-data-var total-verified-members uint u0)

;; Data Maps

;; Extended member profiles
(define-map member-profiles
  principal
  {
    profile-id: uint,
    full-name: (string-ascii 100),
    contact-info: (string-ascii 200),
    residential-address: (string-ascii 300),
    verification-status: uint,
    kyc-completed: bool,
    verified-at: (optional uint),
    created-at: uint,
    updated-at: uint
  }
)

;; Member referrals and network
(define-map member-referrals
  principal
  {
    referrer: (optional principal),
    total-referrals: uint,
    referral-bonus: uint
  }
)

;; Member activity logs
(define-map activity-logs
  { member: principal, activity-id: uint }
  {
    activity-type: (string-ascii 50),
    description: (string-ascii 200),
    timestamp: uint,
    metadata: (string-ascii 300)
  }
)

;; Member reputation scores
(define-map reputation-scores
  principal
  {
    trust-score: uint,
    participation-score: uint,
    reliability-score: uint,
    total-score: uint,
    last-updated: uint
  }
)

;; KYC document hashes (for verification)
(define-map kyc-documents
  principal
  {
    document-hash: (buff 32),
    document-type: (string-ascii 50),
    submitted-at: uint,
    verified-by: (optional principal),
    verification-notes: (string-ascii 200)
  }
)

;; Member notification preferences
(define-map notification-settings
  principal
  {
    email-notifications: bool,
    sms-notifications: bool,
    push-notifications: bool,
    weekly-summary: bool
  }
)

;; Public Functions

;; Create member profile
(define-public (create-profile (full-name (string-ascii 100)) (contact-info (string-ascii 200)) (address (string-ascii 300)))
  (let
    (
      (sender tx-sender)
      (new-profile-id (+ (var-get profile-counter) u1))
    )
    (asserts! (is-none (map-get? member-profiles sender)) ERR-PROFILE-EXISTS)
    (asserts! (> (len full-name) u0) ERR-INVALID-DATA)
    
    (map-set member-profiles sender {
      profile-id: new-profile-id,
      full-name: full-name,
      contact-info: contact-info,
      residential-address: address,
      verification-status: STATUS-PENDING,
      kyc-completed: false,
      verified-at: none,
      created-at: stacks-block-height,
      updated-at: stacks-block-height
    })
    
    (map-set notification-settings sender {
      email-notifications: true,
      sms-notifications: true,
      push-notifications: true,
      weekly-summary: true
    })
    
    (var-set profile-counter new-profile-id)
    (ok new-profile-id)
  )
)

;; Update member profile
(define-public (update-profile (contact-info (string-ascii 200)) (address (string-ascii 300)))
  (let
    (
      (sender tx-sender)
      (profile (unwrap! (map-get? member-profiles sender) ERR-MEMBER-NOT-FOUND))
    )
    (map-set member-profiles sender (merge profile {
      contact-info: contact-info,
      residential-address: address,
      updated-at: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Submit KYC documents
(define-public (submit-kyc (document-hash (buff 32)) (document-type (string-ascii 50)))
  (let
    (
      (sender tx-sender)
      (profile (unwrap! (map-get? member-profiles sender) ERR-MEMBER-NOT-FOUND))
    )
    (asserts! (not (get kyc-completed profile)) ERR-ALREADY-VERIFIED)
    
    (map-set kyc-documents sender {
      document-hash: document-hash,
      document-type: document-type,
      submitted-at: stacks-block-height,
      verified-by: none,
      verification-notes: ""
    })
    
    (ok true)
  )
)

;; Verify member (admin only)
(define-public (verify-member (member principal) (notes (string-ascii 200)))
  (let
    (
      (profile (unwrap! (map-get? member-profiles member) ERR-MEMBER-NOT-FOUND))
      (kyc-doc (unwrap! (map-get? kyc-documents member) ERR-MEMBER-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verification-status profile) STATUS-PENDING) ERR-ALREADY-VERIFIED)
    
    (map-set member-profiles member (merge profile {
      verification-status: STATUS-VERIFIED,
      kyc-completed: true,
      verified-at: (some stacks-block-height),
      updated-at: stacks-block-height
    }))
    
    (map-set kyc-documents member (merge kyc-doc {
      verified-by: (some tx-sender),
      verification-notes: notes
    }))
    
    (var-set total-verified-members (+ (var-get total-verified-members) u1))
    (ok true)
  )
)

;; Add referral
(define-public (add-referral (referrer principal))
  (let
    (
      (sender tx-sender)
      (referrer-data (default-to 
        { referrer: none, total-referrals: u0, referral-bonus: u0 }
        (map-get? member-referrals referrer)
      ))
    )
    (asserts! (is-some (map-get? member-profiles referrer)) ERR-MEMBER-NOT-FOUND)
    (asserts! (is-some (map-get? member-profiles sender)) ERR-MEMBER-NOT-FOUND)
    
    (map-set member-referrals sender {
      referrer: (some referrer),
      total-referrals: u0,
      referral-bonus: u0
    })
    
    (map-set member-referrals referrer {
      referrer: (get referrer referrer-data),
      total-referrals: (+ (get total-referrals referrer-data) u1),
      referral-bonus: (+ (get referral-bonus referrer-data) u50)
    })
    
    (ok true)
  )
)

;; Update reputation score
(define-public (update-reputation (member principal) (trust uint) (participation uint) (reliability uint))
  (let
    (
      (profile (unwrap! (map-get? member-profiles member) ERR-MEMBER-NOT-FOUND))
      (total (+ (+ trust participation) reliability))
    )
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    
    (map-set reputation-scores member {
      trust-score: trust,
      participation-score: participation,
      reliability-score: reliability,
      total-score: total,
      last-updated: stacks-block-height
    })
    
    (ok total)
  )
)

;; Update notification settings
(define-public (update-notifications (email bool) (sms bool) (push bool) (summary bool))
  (let
    (
      (sender tx-sender)
      (profile (unwrap! (map-get? member-profiles sender) ERR-MEMBER-NOT-FOUND))
    )
    (map-set notification-settings sender {
      email-notifications: email,
      sms-notifications: sms,
      push-notifications: push,
      weekly-summary: summary
    })
    
    (ok true)
  )
)

;; Suspend member (admin only)
(define-public (suspend-member (member principal) (reason (string-ascii 200)))
  (let
    (
      (profile (unwrap! (map-get? member-profiles member) ERR-MEMBER-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verification-status profile) STATUS-VERIFIED) ERR-INVALID-STATUS)
    
    (map-set member-profiles member (merge profile {
      verification-status: STATUS-SUSPENDED,
      updated-at: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Reactivate member (admin only)
(define-public (reactivate-member (member principal))
  (let
    (
      (profile (unwrap! (map-get? member-profiles member) ERR-MEMBER-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verification-status profile) STATUS-SUSPENDED) ERR-INVALID-STATUS)
    
    (map-set member-profiles member (merge profile {
      verification-status: STATUS-VERIFIED,
      updated-at: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-profile (member principal))
  (ok (map-get? member-profiles member))
)

(define-read-only (get-verification-status (member principal))
  (ok (get verification-status (unwrap! (map-get? member-profiles member) ERR-MEMBER-NOT-FOUND)))
)

(define-read-only (is-member-verified (member principal))
  (match (map-get? member-profiles member)
    profile (ok (is-eq (get verification-status profile) STATUS-VERIFIED))
    (ok false)
  )
)

(define-read-only (get-kyc-status (member principal))
  (ok (map-get? kyc-documents member))
)

(define-read-only (get-referral-info (member principal))
  (ok (map-get? member-referrals member))
)

(define-read-only (get-reputation (member principal))
  (ok (map-get? reputation-scores member))
)

(define-read-only (get-notification-settings (member principal))
  (ok (map-get? notification-settings member))
)

(define-read-only (get-total-verified-members)
  (ok (var-get total-verified-members))
)

(define-read-only (get-total-profiles)
  (ok (var-get profile-counter))
)

