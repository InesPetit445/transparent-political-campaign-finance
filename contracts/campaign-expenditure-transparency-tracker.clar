;; Campaign Expenditure Transparency Tracker Contract
;; Records and categorizes all campaign spending with vendor verification, purpose documentation, and public accessibility

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-amount (err u203))
(define-constant err-limit-exceeded (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-prohibited-expense (err u206))
(define-constant err-invalid-vendor (err u207))
(define-constant err-invalid-category (err u208))

;; Data Variables
(define-data-var expenditure-counter uint u0)
(define-data-var total-expenditures uint u0)
(define-data-var spending-limit uint u100000000000) ;; 100000 STX in microSTX

;; Data Maps
(define-map expenditures
  uint
  {
    campaign-id: (string-ascii 50),
    vendor: principal,
    amount: uint,
    category: (string-ascii 30),
    purpose: (string-ascii 200),
    timestamp: uint,
    approved: bool,
    receipt-hash: (string-ascii 64)
  }
)

(define-map campaign-expenditures
  (string-ascii 50)
  { 
    total-spent: uint, 
    expenditure-count: uint,
    spending-limit: uint,
    active: bool
  }
)

(define-map category-totals
  { campaign-id: (string-ascii 50), category: (string-ascii 30) }
  { total-spent: uint, count: uint }
)

(define-map verified-vendors
  principal
  {
    name: (string-ascii 100),
    business-type: (string-ascii 50),
    verified: bool,
    verification-date: uint,
    tax-id: (string-ascii 20)
  }
)

(define-map prohibited-categories
  (string-ascii 30)
  { prohibited: bool, reason: (string-ascii 100) }
)

(define-map vendor-totals
  { vendor: principal, campaign-id: (string-ascii 50) }
  { total-paid: uint, payment-count: uint }
)

;; Private Functions
(define-private (is-category-prohibited (category (string-ascii 30)))
  (let ((category-info (map-get? prohibited-categories category)))
    (if (is-some category-info)
      (get prohibited (unwrap-panic category-info))
      false
    )
  )
)

(define-private (is-vendor-verified (vendor principal))
  (let ((vendor-info (map-get? verified-vendors vendor)))
    (if (is-some vendor-info)
      (get verified (unwrap-panic vendor-info))
      false
    )
  )
)

(define-private (check-spending-limit (campaign-id (string-ascii 50)) (amount uint))
  (let (
    (campaign-info (default-to { total-spent: u0, expenditure-count: u0, spending-limit: (var-get spending-limit), active: true }
                     (map-get? campaign-expenditures campaign-id)))
    (current-spent (get total-spent campaign-info))
    (limit (get spending-limit campaign-info))
  )
    (<= (+ current-spent amount) limit)
  )
)

;; Public Functions

;; Register a campaign for expenditure tracking
(define-public (register-campaign-expenditure (campaign-id (string-ascii 50)) (limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? campaign-expenditures campaign-id)) err-already-exists)
    (ok (map-set campaign-expenditures campaign-id {
      total-spent: u0,
      expenditure-count: u0,
      spending-limit: limit,
      active: true
    }))
  )
)

;; Verify a vendor
(define-public (verify-vendor (vendor principal) (name (string-ascii 100)) (business-type (string-ascii 50)) (tax-id (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set verified-vendors vendor {
      name: name,
      business-type: business-type,
      verified: true,
      verification-date: stacks-block-height,
      tax-id: tax-id
    }))
  )
)

;; Set prohibited expense category
(define-public (set-prohibited-category (category (string-ascii 30)) (prohibited bool) (reason (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set prohibited-categories category {
      prohibited: prohibited,
      reason: reason
    }))
  )
)

;; Record an expenditure
(define-public (record-expenditure 
  (campaign-id (string-ascii 50)) 
  (vendor principal) 
  (amount uint) 
  (category (string-ascii 30)) 
  (purpose (string-ascii 200))
  (receipt-hash (string-ascii 64)))
  (let (
    (expenditure-id (+ (var-get expenditure-counter) u1))
    (campaign-info (unwrap! (map-get? campaign-expenditures campaign-id) err-not-found))
    (category-info (default-to { total-spent: u0, count: u0 }
                     (map-get? category-totals { campaign-id: campaign-id, category: category })))
    (vendor-info (default-to { total-paid: u0, payment-count: u0 }
                   (map-get? vendor-totals { vendor: vendor, campaign-id: campaign-id })))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active campaign-info) err-unauthorized)
    (asserts! (is-vendor-verified vendor) err-invalid-vendor)
    (asserts! (not (is-category-prohibited category)) err-prohibited-expense)
    (asserts! (check-spending-limit campaign-id amount) err-limit-exceeded)
    
    ;; Record the expenditure
    (map-set expenditures expenditure-id {
      campaign-id: campaign-id,
      vendor: vendor,
      amount: amount,
      category: category,
      purpose: purpose,
      timestamp: stacks-block-height,
      approved: true,
      receipt-hash: receipt-hash
    })
    
    ;; Update campaign totals
    (map-set campaign-expenditures campaign-id
      (merge campaign-info {
        total-spent: (+ (get total-spent campaign-info) amount),
        expenditure-count: (+ (get expenditure-count campaign-info) u1)
      })
    )
    
    ;; Update category totals
    (map-set category-totals 
      { campaign-id: campaign-id, category: category }
      {
        total-spent: (+ (get total-spent category-info) amount),
        count: (+ (get count category-info) u1)
      }
    )
    
    ;; Update vendor totals
    (map-set vendor-totals
      { vendor: vendor, campaign-id: campaign-id }
      {
        total-paid: (+ (get total-paid vendor-info) amount),
        payment-count: (+ (get payment-count vendor-info) u1)
      }
    )
    
    ;; Update global counters
    (var-set expenditure-counter expenditure-id)
    (var-set total-expenditures (+ (var-get total-expenditures) amount))
    
    (ok expenditure-id)
  )
)

;; Toggle campaign expenditure status
(define-public (toggle-campaign-expenditure-status (campaign-id (string-ascii 50)))
  (let ((campaign-info (unwrap! (map-get? campaign-expenditures campaign-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set campaign-expenditures campaign-id
      (merge campaign-info { active: (not (get active campaign-info)) })
    ))
  )
)

;; Update spending limit for a campaign
(define-public (update-spending-limit (campaign-id (string-ascii 50)) (new-limit uint))
  (let ((campaign-info (unwrap! (map-get? campaign-expenditures campaign-id) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set campaign-expenditures campaign-id
      (merge campaign-info { spending-limit: new-limit })
    ))
  )
)

;; Read-only Functions

;; Get expenditure details
(define-read-only (get-expenditure (expenditure-id uint))
  (map-get? expenditures expenditure-id)
)

;; Get campaign expenditure summary
(define-read-only (get-campaign-expenditure-summary (campaign-id (string-ascii 50)))
  (map-get? campaign-expenditures campaign-id)
)

;; Get category totals for a campaign
(define-read-only (get-category-total (campaign-id (string-ascii 50)) (category (string-ascii 30)))
  (map-get? category-totals { campaign-id: campaign-id, category: category })
)

;; Get vendor verification status
(define-read-only (get-vendor-verification (vendor principal))
  (map-get? verified-vendors vendor)
)

;; Get vendor payment totals for a campaign
(define-read-only (get-vendor-total (vendor principal) (campaign-id (string-ascii 50)))
  (map-get? vendor-totals { vendor: vendor, campaign-id: campaign-id })
)

;; Check if category is prohibited
(define-read-only (get-category-status (category (string-ascii 30)))
  (map-get? prohibited-categories category)
)

;; Get total expenditures count
(define-read-only (get-expenditure-count)
  (ok (var-get expenditure-counter))
)

;; Get total expenditures amount
(define-read-only (get-total-expenditures)
  (ok (var-get total-expenditures))
)

;; Get global spending limit
(define-read-only (get-spending-limit)
  (ok (var-get spending-limit))
)

;; title: campaign-expenditure-transparency-tracker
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

