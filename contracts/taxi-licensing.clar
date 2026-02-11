;; RideChain Taxi Licensing Smart Contract
;; A comprehensive blockchain-based taxi driver licensing and verification system

;; Constants for error handling
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-DRIVER-NOT-FOUND (err u101))
(define-constant ERR-DRIVER-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-LICENSE-DURATION (err u103))
(define-constant ERR-LICENSE-NOT-FOUND (err u104))
(define-constant ERR-LICENSE-EXPIRED (err u105))
(define-constant ERR-LICENSE-SUSPENDED (err u106))
(define-constant ERR-INSUFFICIENT-BALANCE (err u107))
(define-constant ERR-INVALID-RATING (err u108))
(define-constant ERR-ALREADY-VOTED (err u109))

;; Contract owner and administrative constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-LICENSE-DURATION u7) ;; Minimum 7 days
(define-constant MAX-LICENSE-DURATION u1095) ;; Maximum 3 years
(define-constant LICENSE-FEE u1000000) ;; 1 STX in microSTX
(define-constant RENEWAL-FEE u750000) ;; 0.75 STX in microSTX

;; Data variables
(define-data-var next-license-id uint u1)
(define-data-var total-drivers uint u0)
(define-data-var total-active-licenses uint u0)
(define-data-var contract-balance uint u0)

;; License status enumeration
(define-constant LICENSE-ACTIVE u1)
(define-constant LICENSE-EXPIRED u2)
(define-constant LICENSE-SUSPENDED u3)
(define-constant LICENSE-REVOKED u4)

;; Driver profile structure
(define-map drivers
  principal
  {
    full-name: (string-ascii 100),
    driver-license-number: (string-ascii 50),
    email: (string-ascii 100),
    phone: (string-ascii 20),
    registration-date: uint,
    is-verified: bool,
    total-rides: uint,
    rating-sum: uint,
    rating-count: uint,
    background-check-status: bool
  }
)

;; License records
(define-map licenses
  uint
  {
    driver: principal,
    issue-date: uint,
    expiration-date: uint,
    status: uint,
    license-type: (string-ascii 50),
    issuing-authority: principal
  }
)

;; Driver to license ID mapping
(define-map driver-licenses
  principal
  uint
)

;; Administrative authorities
(define-map authorities
  principal
  bool
)

;; Rating votes tracking
(define-map rating-votes
  { driver: principal, voter: principal }
  bool
)

;; License fee payments
(define-map fee-payments
  uint
  { amount: uint, paid-by: principal, payment-date: uint }
)

;; Initialize contract owner as authority
(map-set authorities CONTRACT-OWNER true)

;; Helper function to check if caller is authorized
(define-private (is-authorized (caller principal))
  (or 
    (is-eq caller CONTRACT-OWNER)
    (default-to false (map-get? authorities caller))
  )
)

;; Helper function to get current block height as timestamp
(define-private (get-block-timestamp)
  stacks-block-height
)

;; Helper function to calculate license expiration date
(define-private (calculate-expiration (duration-days uint))
  (+ (get-block-timestamp) (* duration-days u144)) ;; Assuming ~144 blocks per day
)

;; Helper function to check if license is expired
(define-private (is-license-expired (expiration uint))
  (> (get-block-timestamp) expiration)
)

;; Register a new driver
(define-public (register-driver 
  (full-name (string-ascii 100))
  (driver-license-number (string-ascii 50))
  (email (string-ascii 100))
  (phone (string-ascii 20))
)
  (let (
    (caller tx-sender)
    (existing-driver (map-get? drivers caller))
  )
    (if (is-some existing-driver)
      ERR-DRIVER-ALREADY-REGISTERED
      (begin
        (map-set drivers caller {
          full-name: full-name,
          driver-license-number: driver-license-number,
          email: email,
          phone: phone,
          registration-date: (get-block-timestamp),
          is-verified: false,
          total-rides: u0,
          rating-sum: u0,
          rating-count: u0,
          background-check-status: false
        })
        (var-set total-drivers (+ (var-get total-drivers) u1))
        (ok true)
      )
    )
  )
)

;; Verify a driver (admin only)
(define-public (verify-driver (driver principal))
  (let (
    (caller tx-sender)
    (driver-data (map-get? drivers driver))
  )
    (if (not (is-authorized caller))
      ERR-UNAUTHORIZED
      (if (is-none driver-data)
        ERR-DRIVER-NOT-FOUND
        (begin
          (map-set drivers driver 
            (merge (unwrap-panic driver-data) { is-verified: true, background-check-status: true })
          )
          (ok true)
        )
      )
    )
  )
)

;; Issue a license to a verified driver
(define-public (issue-license (driver principal) (duration-days uint) (license-type (string-ascii 50)))
  (let (
    (caller tx-sender)
    (driver-data (map-get? drivers driver))
    (current-license-id (var-get next-license-id))
    (issue-date (get-block-timestamp))
    (expiration-date (calculate-expiration duration-days))
  )
    (if (not (is-authorized caller))
      ERR-UNAUTHORIZED
      (if (is-none driver-data)
        ERR-DRIVER-NOT-FOUND
        (if (or (< duration-days MIN-LICENSE-DURATION) (> duration-days MAX-LICENSE-DURATION))
          ERR-INVALID-LICENSE-DURATION
          (if (not (get is-verified (unwrap-panic driver-data)))
            ERR-UNAUTHORIZED
            (begin
              ;; Create license record
              (map-set licenses current-license-id {
                driver: driver,
                issue-date: issue-date,
                expiration-date: expiration-date,
                status: LICENSE-ACTIVE,
                license-type: license-type,
                issuing-authority: caller
              })
              ;; Map driver to license
              (map-set driver-licenses driver current-license-id)
              ;; Record fee payment
              (map-set fee-payments current-license-id {
                amount: LICENSE-FEE,
                paid-by: driver,
                payment-date: issue-date
              })
              ;; Update counters
              (var-set next-license-id (+ current-license-id u1))
              (var-set total-active-licenses (+ (var-get total-active-licenses) u1))
              (var-set contract-balance (+ (var-get contract-balance) LICENSE-FEE))
              (ok current-license-id)
            )
          )
        )
      )
    )
  )
)

;; Renew an existing license
(define-public (renew-license (license-id uint) (additional-days uint))
  (let (
    (caller tx-sender)
    (license-data (map-get? licenses license-id))
  )
    (if (is-none license-data)
      ERR-LICENSE-NOT-FOUND
      (let (
        (license (unwrap-panic license-data))
        (driver (get driver license))
        (current-expiration (get expiration-date license))
        (new-expiration (+ current-expiration (* additional-days u144)))
      )
        (if (not (or (is-eq caller driver) (is-authorized caller)))
          ERR-UNAUTHORIZED
          (if (not (is-eq (get status license) LICENSE-ACTIVE))
            ERR-LICENSE-SUSPENDED
            (begin
              (map-set licenses license-id 
                (merge license { expiration-date: new-expiration })
              )
              (map-set fee-payments license-id {
                amount: RENEWAL-FEE,
                paid-by: caller,
                payment-date: (get-block-timestamp)
              })
              (var-set contract-balance (+ (var-get contract-balance) RENEWAL-FEE))
              (ok new-expiration)
            )
          )
        )
      )
    )
  )
)

;; Suspend a license (admin only)
(define-public (suspend-license (license-id uint))
  (let (
    (caller tx-sender)
    (license-data (map-get? licenses license-id))
  )
    (if (not (is-authorized caller))
      ERR-UNAUTHORIZED
      (if (is-none license-data)
        ERR-LICENSE-NOT-FOUND
        (begin
          (map-set licenses license-id 
            (merge (unwrap-panic license-data) { status: LICENSE-SUSPENDED })
          )
          (var-set total-active-licenses (- (var-get total-active-licenses) u1))
          (ok true)
        )
      )
    )
  )
)

;; Reactivate a suspended license (admin only)
(define-public (reactivate-license (license-id uint))
  (let (
    (caller tx-sender)
    (license-data (map-get? licenses license-id))
  )
    (if (not (is-authorized caller))
      ERR-UNAUTHORIZED
      (if (is-none license-data)
        ERR-LICENSE-NOT-FOUND
        (let ((license (unwrap-panic license-data)))
          (if (not (is-eq (get status license) LICENSE-SUSPENDED))
            ERR-LICENSE-NOT-FOUND
            (if (is-license-expired (get expiration-date license))
              ERR-LICENSE-EXPIRED
              (begin
                (map-set licenses license-id 
                  (merge license { status: LICENSE-ACTIVE })
                )
                (var-set total-active-licenses (+ (var-get total-active-licenses) u1))
                (ok true)
              )
            )
          )
        )
      )
    )
  )
)

;; Rate a driver (public function)
(define-public (rate-driver (driver principal) (rating uint))
  (let (
    (caller tx-sender)
    (driver-data (map-get? drivers driver))
    (vote-key { driver: driver, voter: caller })
    (already-voted (map-get? rating-votes vote-key))
  )
    (if (or (< rating u1) (> rating u5))
      ERR-INVALID-RATING
      (if (is-some already-voted)
        ERR-ALREADY-VOTED
        (if (is-none driver-data)
          ERR-DRIVER-NOT-FOUND
          (let ((current-driver (unwrap-panic driver-data)))
            (begin
              (map-set drivers driver 
                (merge current-driver {
                  rating-sum: (+ (get rating-sum current-driver) rating),
                  rating-count: (+ (get rating-count current-driver) u1)
                })
              )
              (map-set rating-votes vote-key true)
              (ok true)
            )
          )
        )
      )
    )
  )
)

;; Add administrative authority (owner only)
(define-public (add-authority (new-authority principal))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (map-set authorities new-authority true)
      (ok true)
    )
    ERR-UNAUTHORIZED
  )
)

;; Remove administrative authority (owner only)
(define-public (remove-authority (authority principal))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (map-delete authorities authority)
      (ok true)
    )
    ERR-UNAUTHORIZED
  )
)

;; Public read-only functions

;; Verify driver status and license validity
(define-read-only (verify-driver-status (driver principal))
  (let (
    (driver-data (map-get? drivers driver))
    (license-id (map-get? driver-licenses driver))
  )
    (if (is-none driver-data)
      { valid: false, reason: "Driver not registered" }
      (if (is-none license-id)
        { valid: false, reason: "No license found" }
        (let (
          (license-data (map-get? licenses (unwrap-panic license-id)))
        )
          (if (is-none license-data)
            { valid: false, reason: "License record not found" }
            (let ((license (unwrap-panic license-data)))
              (if (not (is-eq (get status license) LICENSE-ACTIVE))
                { valid: false, reason: "License not active" }
                (if (is-license-expired (get expiration-date license))
                  { valid: false, reason: "License expired" }
                  { valid: true, reason: "Valid license" }
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Get driver information
(define-read-only (get-driver-info (driver principal))
  (map-get? drivers driver)
)

;; Get license information
(define-read-only (get-license-info (license-id uint))
  (map-get? licenses license-id)
)

;; Get driver's license ID
(define-read-only (get-driver-license-id (driver principal))
  (map-get? driver-licenses driver)
)

;; Calculate driver rating
(define-read-only (get-driver-rating (driver principal))
  (let (
    (driver-data (map-get? drivers driver))
  )
    (if (is-none driver-data)
      none
      (let (
        (data (unwrap-panic driver-data))
        (rating-sum (get rating-sum data))
        (rating-count (get rating-count data))
      )
        (if (is-eq rating-count u0)
          (some u0)
          (some (/ rating-sum rating-count))
        )
      )
    )
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-drivers: (var-get total-drivers),
    total-active-licenses: (var-get total-active-licenses),
    next-license-id: (var-get next-license-id),
    contract-balance: (var-get contract-balance)
  }
)

;; Check if principal is authorized
(define-read-only (is-authority (principal-to-check principal))
  (default-to false (map-get? authorities principal-to-check))
)

;; Get license fee information
(define-read-only (get-fee-info)
  {
    license-fee: LICENSE-FEE,
    renewal-fee: RENEWAL-FEE,
    min-duration: MIN-LICENSE-DURATION,
    max-duration: MAX-LICENSE-DURATION
  }
)

;; title: taxi-licensing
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

