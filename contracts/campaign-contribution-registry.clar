;; Campaign Contribution Registry Contract
;; Tracks all campaign contributions with donor verification, contribution limit monitoring, and regulatory compliance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-limit-exceeded (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-foreign-donor (err u106))
(define-constant err-corporate-restricted (err u107))
(define-constant err-invalid-donor (err u108))

;; Data Variables
(define-data-var contribution-counter uint u0)
(define-data-var individual-contribution-limit uint u5000000000) ;; 5000 STX in microSTX
(define-data-var corporate-contribution-limit uint u10000000000) ;; 10000 STX in microSTX
(define-data-var total-contributions uint u0)

;; Data Maps
(define-map contributions
  uint
  {
    donor: principal,
    campaign-id: (string-ascii 50),
    amount: uint,
    timestamp: uint,
    donor-type: (string-ascii 20),
    verified: bool,
    country: (string-ascii 3),
    privacy-level: uint
  }
)

(define-map donor-totals
  { donor: principal, campaign-id: (string-ascii 50) }
  { total-contributed: uint, contribution-count: uint }
)

(define-map campaigns
  (string-ascii 50)
  {
    name: (string-ascii 100),
    candidate: principal,
    active: bool,
    total-received: uint,
    contribution-limit: uint,
    created-at: uint
  }
)

(define-map verified-donors
  principal
  {
    name: (string-ascii 100),
    donor-type: (string-ascii 20),
    country: (string-ascii 3),
    verified: bool,
    verification-date: uint
  }
)

(define-map donor-privacy-settings
  principal
  { privacy-level: uint }
)

;; Private Functions
(define-private (is-foreign-donor (donor principal))
  (let ((donor-info (map-get? verified-donors donor)))
    (if (is-some donor-info)
      (not (is-eq (get country (unwrap-panic donor-info)) "USA"))
      false
    )
  )
)

(define-private (is-corporate-donor (donor principal))
  (let ((donor-info (map-get? verified-donors donor)))
    (if (is-some donor-info)
      (is-eq (get donor-type (unwrap-panic donor-info)) "corporate")
      false
    )
  )
)

(define-private (get-contribution-limit (donor principal))
  (if (is-corporate-donor donor)
    (var-get corporate-contribution-limit)
    (var-get individual-contribution-limit)
  )
)

(define-private (check-contribution-limit (donor principal) (campaign-id (string-ascii 50)) (amount uint))
  (let (
    (donor-total-info (default-to { total-contributed: u0, contribution-count: u0 } 
                        (map-get? donor-totals { donor: donor, campaign-id: campaign-id })))
    (current-total (get total-contributed donor-total-info))
    (limit (get-contribution-limit donor))
  )
    (<= (+ current-total amount) limit)
  )
)

;; Public Functions

;; Register a new campaign
(define-public (register-campaign (campaign-id (string-ascii 50)) (name (string-ascii 100)) (contribution-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? campaigns campaign-id)) err-already-exists)
    (ok (map-set campaigns campaign-id {
      name: name,
      candidate: tx-sender,
      active: true,
      total-received: u0,
      contribution-limit: contribution-limit,
      created-at: stacks-block-height
    }))
  )
)

;; Verify a donor
(define-public (verify-donor (donor principal) (name (string-ascii 100)) (donor-type (string-ascii 20)) (country (string-ascii 3)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set verified-donors donor {
      name: name,
      donor-type: donor-type,
      country: country,
      verified: true,
      verification-date: stacks-block-height
    }))
  )
)

;; Set donor privacy preferences
(define-public (set-privacy-level (level uint))
  (begin
    (asserts! (<= level u3) err-invalid-amount)
    (ok (map-set donor-privacy-settings tx-sender { privacy-level: level }))
  )
)

;; Record a contribution
(define-public (record-contribution (campaign-id (string-ascii 50)) (amount uint))
  (let (
    (contribution-id (+ (var-get contribution-counter) u1))
    (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
    (donor-info (unwrap! (map-get? verified-donors tx-sender) err-invalid-donor))
    (privacy-settings (default-to { privacy-level: u0 } (map-get? donor-privacy-settings tx-sender)))
    (donor-total-info (default-to { total-contributed: u0, contribution-count: u0 } 
                        (map-get? donor-totals { donor: tx-sender, campaign-id: campaign-id })))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active campaign) err-unauthorized)
    (asserts! (get verified donor-info) err-invalid-donor)
    (asserts! (not (is-foreign-donor tx-sender)) err-foreign-donor)
    (asserts! (check-contribution-limit tx-sender campaign-id amount) err-limit-exceeded)
    
    ;; Record the contribution
    (map-set contributions contribution-id {
      donor: tx-sender,
      campaign-id: campaign-id,
      amount: amount,
      timestamp: stacks-block-height,
      donor-type: (get donor-type donor-info),
      verified: true,
      country: (get country donor-info),
      privacy-level: (get privacy-level privacy-settings)
    })
    
    ;; Update donor totals
    (map-set donor-totals 
      { donor: tx-sender, campaign-id: campaign-id }
      { 
        total-contributed: (+ (get total-contributed donor-total-info) amount),
        contribution-count: (+ (get contribution-count donor-total-info) u1)
      }
    )
    
    ;; Update campaign totals
    (map-set campaigns campaign-id
      (merge campaign { total-received: (+ (get total-received campaign) amount) })
    )
    
    ;; Update global counter
    (var-set contribution-counter contribution-id)
    (var-set total-contributions (+ (var-get total-contributions) amount))
    
    (ok contribution-id)
  )
)

;; Update campaign status
(define-public (toggle-campaign-status (campaign-id (string-ascii 50)))
  (let ((campaign (unwrap! (map-get? campaigns campaign-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set campaigns campaign-id
      (merge campaign { active: (not (get active campaign)) })
    ))
  )
)

;; Read-only Functions

;; Get contribution details
(define-read-only (get-contribution (contribution-id uint))
  (map-get? contributions contribution-id)
)

;; Get campaign details
(define-read-only (get-campaign (campaign-id (string-ascii 50)))
  (map-get? campaigns campaign-id)
)

;; Get donor total contributions to a campaign
(define-read-only (get-donor-total (donor principal) (campaign-id (string-ascii 50)))
  (map-get? donor-totals { donor: donor, campaign-id: campaign-id })
)

;; Get donor verification status
(define-read-only (get-donor-verification (donor principal))
  (map-get? verified-donors donor)
)

;; Get total contributions count
(define-read-only (get-contribution-count)
  (ok (var-get contribution-counter))
)

;; Get total contributions amount
(define-read-only (get-total-contributions)
  (ok (var-get total-contributions))
)

;; Get individual contribution limit
(define-read-only (get-individual-limit)
  (ok (var-get individual-contribution-limit))
)

;; Get corporate contribution limit
(define-read-only (get-corporate-limit)
  (ok (var-get corporate-contribution-limit))
)

;; Get donor privacy settings
(define-read-only (get-privacy-settings (donor principal))
  (map-get? donor-privacy-settings donor)
)

;; title: campaign-contribution-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

