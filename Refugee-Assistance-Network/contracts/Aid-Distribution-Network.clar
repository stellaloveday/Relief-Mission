;; Humanitarian Aid Distribution System Smart Contract
;; A transparent blockchain-based system for managing refugee registration, resource allocation,
;; donation tracking, and aid distribution with built-in verification and accountability measures

;; Contract administrator - humanitarian organization managing the aid distribution
(define-constant contract-administrator tx-sender)

;; Error codes for various validation and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1001))
(define-constant ERR-REFUGEE-NOT-FOUND (err u1002))
(define-constant ERR-REFUGEE-ALREADY-REGISTERED (err u1003))
(define-constant ERR-INVALID-RESOURCE-TYPE (err u1004))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u1005))
(define-constant ERR-INVALID-AMOUNT (err u1006))
(define-constant ERR-DONATION-FAILED (err u1007))
(define-constant ERR-ALREADY-VERIFIED (err u1008))
(define-constant ERR-NOT-VERIFIED (err u1009))
(define-constant ERR-INVALID-PRIORITY-LEVEL (err u1010))
(define-constant ERR-RESOURCE-LIMIT-EXCEEDED (err u1011))
(define-constant ERR-INVALID-INPUT (err u1012))
(define-constant ERR-INVALID-STRING-LENGTH (err u1013))
(define-constant ERR-INVALID-AGE (err u1014))
(define-constant ERR-INVALID-FAMILY-SIZE (err u1015))

;; Validation thresholds and limits for donations and resources
(define-constant minimum-donation-amount u1000000)
(define-constant maximum-resource-allocation u10000000)
(define-constant supported-resource-types (list "food" "shelter" "medical" "education" "clothing"))
(define-constant maximum-age-limit u120)
(define-constant maximum-family-size-limit u50)
(define-constant minimum-name-length u1)
(define-constant maximum-name-length u50)
(define-constant minimum-location-length u1)
(define-constant maximum-location-length u100)
(define-constant minimum-role-length u1)
(define-constant maximum-role-length u20)
(define-constant maximum-message-length u200)
(define-constant minimum-requested-amount u1)
(define-constant maximum-requested-amount u1000000)

;; Storage for refugee beneficiary profiles with personal details and aid history
(define-map refugee-beneficiaries
  { beneficiary-id: uint }
  {
    wallet-address: principal,
    full-name: (string-ascii 50),
    age: uint,
    family-size: uint,
    current-location: (string-ascii 100),
    registration-date: uint,
    verification-status: bool,
    urgency-priority: uint,
    total-aid-received: uint
  }
)

;; Central resource inventory tracking availability and allocation by resource type
(define-map resource-inventory
  { resource-category: (string-ascii 9) }
  {
    available-quantity: uint,
    allocated-quantity: uint,
    cost-per-unit: uint
  }
)

;; Individual aid allocations linking beneficiaries to specific resource distributions
(define-map aid-allocations
  { beneficiary-id: uint, resource-category: (string-ascii 9) }
  {
    allocated-quantity: uint,
    allocation-timestamp: uint,
    distribution-status: (string-ascii 11),
    approved-by: (optional principal)
  }
)

;; Donation ledger for complete transparency and donor recognition
(define-map donation-records
  { donation-id: uint }
  {
    donor-address: principal,
    donation-amount: uint,
    resource-category: (string-ascii 9),
    donation-timestamp: uint,
    donor-message: (optional (string-ascii 200))
  }
)

;; Registry of verified personnel authorized to approve aid distributions
(define-map verified-personnel
  { personnel-address: principal }
  { personnel-role: (string-ascii 20), authorization-timestamp: uint }
)

;; Sequential ID generators for unique identification
(define-data-var next-beneficiary-id uint u0)
(define-data-var next-donation-id uint u0)

;; Aggregate statistics for reporting and transparency
(define-data-var cumulative-donations uint u0)
(define-data-var registered-beneficiaries-count uint u0)
(define-data-var total-aid-allocations uint u0)

;; Emergency control mechanism for system maintenance or security
(define-data-var system-paused bool false)

;; Validates whether the caller has personnel authorization
(define-private (has-personnel-authorization (caller-address principal))
  (is-some (map-get? verified-personnel { personnel-address: caller-address }))
)

;; Checks if the provided resource type is supported by the system
(define-private (is-supported-resource-type (resource-category (string-ascii 9)))
  (is-some (index-of supported-resource-types resource-category))
)

;; Validates urgency priority level is within acceptable range
(define-private (is-valid-urgency-priority (priority-level uint))
  (and (>= priority-level u1) (<= priority-level u5))
)

;; Validates string input length against minimum and maximum bounds
(define-private (meets-length-requirements (input-string (string-ascii 200)) (min-length uint) (max-length uint))
  (let ((string-length (len input-string)))
    (and (>= string-length min-length) (<= string-length max-length))
  )
)

;; Validates age is within realistic human lifespan bounds
(define-private (is-valid-age-value (age-value uint))
  (and (> age-value u0) (<= age-value maximum-age-limit))
)

;; Validates family size is within reasonable limits
(define-private (is-valid-family-size-value (size-value uint))
  (and (>= size-value u1) (<= size-value maximum-family-size-limit))
)

;; Retrieves beneficiary record if it exists in the system
(define-private (get-beneficiary-record (beneficiary-id uint))
  (map-get? refugee-beneficiaries { beneficiary-id: beneficiary-id })
)

;; Validates that a principal address is not the default/invalid principal
(define-private (is-valid-principal-address (address-to-check principal))
  (not (is-eq address-to-check 'SP000000000000000000002Q6VF78))
)

;; Validates requested resource amount is within acceptable bounds
(define-private (is-valid-amount-requested (amount-value uint))
  (and (>= amount-value minimum-requested-amount) (<= amount-value maximum-requested-amount))
)

;; Validates optional message content length if provided
(define-private (is-valid-message-content (message-content (optional (string-ascii 200))))
  (match message-content
    provided-message (<= (len provided-message) maximum-message-length)
    true
  )
)

;; Calculates adjusted allocation based on urgency and family circumstances
(define-private (compute-adjusted-allocation (urgency-priority uint) (family-size uint) (base-quantity uint))
  (let ((urgency-multiplier (if (>= urgency-priority u4) u2 u1))
        (family-multiplier (if (> family-size u3) u2 u1)))
    (* base-quantity urgency-multiplier family-multiplier)
  )
)

;; Verifies system is not in paused state
(define-private (verify-system-active)
  (not (var-get system-paused))
)

;; Grants authorization to personnel for aid approval and verification
(define-public (authorize-personnel (personnel-address principal) (assigned-role (string-ascii 20)))
  (begin
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal-address personnel-address) ERR-INVALID-INPUT)
    (asserts! (meets-length-requirements assigned-role minimum-role-length maximum-role-length) ERR-INVALID-STRING-LENGTH)
    
    (ok (map-set verified-personnel 
      { personnel-address: personnel-address }
      { personnel-role: assigned-role, authorization-timestamp: block-height }
    ))
  )
)

;; Registers a new refugee beneficiary in the aid distribution system
(define-public (register-beneficiary 
  (full-name (string-ascii 50))
  (age uint)
  (family-size uint)
  (current-location (string-ascii 100))
  (urgency-priority uint)
)
  (let ((assigned-beneficiary-id (+ (var-get next-beneficiary-id) u1)))
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (meets-length-requirements full-name minimum-name-length maximum-name-length) ERR-INVALID-STRING-LENGTH)
    (asserts! (is-valid-age-value age) ERR-INVALID-AGE)
    (asserts! (is-valid-family-size-value family-size) ERR-INVALID-FAMILY-SIZE)
    (asserts! (meets-length-requirements current-location minimum-location-length maximum-location-length) ERR-INVALID-STRING-LENGTH)
    (asserts! (is-valid-urgency-priority urgency-priority) ERR-INVALID-PRIORITY-LEVEL)
    (asserts! (is-none (map-get? refugee-beneficiaries { beneficiary-id: assigned-beneficiary-id })) ERR-REFUGEE-ALREADY-REGISTERED)
    
    (map-set refugee-beneficiaries
      { beneficiary-id: assigned-beneficiary-id }
      {
        wallet-address: tx-sender,
        full-name: full-name,
        age: age,
        family-size: family-size,
        current-location: current-location,
        registration-date: block-height,
        verification-status: false,
        urgency-priority: urgency-priority,
        total-aid-received: u0
      }
    )
    
    (var-set next-beneficiary-id assigned-beneficiary-id)
    (var-set registered-beneficiaries-count (+ (var-get registered-beneficiaries-count) u1))
    
    (ok assigned-beneficiary-id)
  )
)

;; Verifies a beneficiary's identity and eligibility for aid
(define-public (verify-beneficiary (beneficiary-id uint))
  (let ((beneficiary-record (unwrap! (get-beneficiary-record beneficiary-id) ERR-REFUGEE-NOT-FOUND)))
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> beneficiary-id u0) ERR-INVALID-INPUT)
    (asserts! (has-personnel-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get verification-status beneficiary-record)) ERR-ALREADY-VERIFIED)
    
    (ok (map-set refugee-beneficiaries
      { beneficiary-id: beneficiary-id }
      (merge beneficiary-record { verification-status: true })
    ))
  )
)

;; Initializes a resource category in the inventory system
(define-public (setup-resource-category 
  (resource-category (string-ascii 9))
  (initial-quantity uint)
  (cost-per-unit uint)
)
  (begin
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-supported-resource-type resource-category) ERR-INVALID-RESOURCE-TYPE)
    (asserts! (> initial-quantity u0) ERR-INVALID-AMOUNT)
    (asserts! (> cost-per-unit u0) ERR-INVALID-AMOUNT)
    
    (ok (map-set resource-inventory
      { resource-category: resource-category }
      {
        available-quantity: initial-quantity,
        allocated-quantity: u0,
        cost-per-unit: cost-per-unit
      }
    ))
  )
)

;; Processes donations of resources to expand available aid
(define-public (contribute-resources 
  (resource-category (string-ascii 9))
  (donation-quantity uint)
  (donor-message (optional (string-ascii 200)))
)
  (let ((assigned-donation-id (+ (var-get next-donation-id) u1))
        (inventory-record (unwrap! (map-get? resource-inventory { resource-category: resource-category }) ERR-INVALID-RESOURCE-TYPE))
        (total-donation-value (* donation-quantity (get cost-per-unit inventory-record))))
    
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-supported-resource-type resource-category) ERR-INVALID-RESOURCE-TYPE)
    (asserts! (> donation-quantity u0) ERR-INVALID-AMOUNT)
    (asserts! (>= total-donation-value minimum-donation-amount) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-message-content donor-message) ERR-INVALID-STRING-LENGTH)
    
    (unwrap! (stx-transfer? total-donation-value tx-sender (as-contract tx-sender)) ERR-DONATION-FAILED)
    
    (map-set donation-records
      { donation-id: assigned-donation-id }
      {
        donor-address: tx-sender,
        donation-amount: total-donation-value,
        resource-category: resource-category,
        donation-timestamp: block-height,
        donor-message: donor-message
      }
    )
    
    (map-set resource-inventory
      { resource-category: resource-category }
      (merge inventory-record { available-quantity: (+ (get available-quantity inventory-record) donation-quantity) })
    )
    
    (var-set next-donation-id assigned-donation-id)
    (var-set cumulative-donations (+ (var-get cumulative-donations) total-donation-value))
    
    (ok assigned-donation-id)
  )
)

;; Allocates resources to verified beneficiaries based on need assessment
(define-public (distribute-aid 
  (beneficiary-id uint)
  (resource-category (string-ascii 9))
  (requested-quantity uint)
)
  (begin
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> beneficiary-id u0) ERR-INVALID-INPUT)
    (asserts! (is-supported-resource-type resource-category) ERR-INVALID-RESOURCE-TYPE)
    (asserts! (is-valid-amount-requested requested-quantity) ERR-INVALID-AMOUNT)
    (asserts! (has-personnel-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    (let ((beneficiary-record (unwrap! (get-beneficiary-record beneficiary-id) ERR-REFUGEE-NOT-FOUND))
          (inventory-record (unwrap! (map-get? resource-inventory { resource-category: resource-category }) ERR-INVALID-RESOURCE-TYPE))
          (computed-quantity (compute-adjusted-allocation 
            (get urgency-priority beneficiary-record)
            (get family-size beneficiary-record)
            requested-quantity))
          (final-allocation (if (<= computed-quantity maximum-resource-allocation) computed-quantity requested-quantity)))
      
      (asserts! (get verification-status beneficiary-record) ERR-NOT-VERIFIED)
      (asserts! (>= (get available-quantity inventory-record) final-allocation) ERR-INSUFFICIENT-RESOURCES)
      
      (map-set aid-allocations
        { beneficiary-id: beneficiary-id, resource-category: resource-category }
        {
          allocated-quantity: final-allocation,
          allocation-timestamp: block-height,
          distribution-status: "approved",
          approved-by: (some tx-sender)
        }
      )
      
      (map-set resource-inventory
        { resource-category: resource-category }
        (merge inventory-record {
          available-quantity: (- (get available-quantity inventory-record) final-allocation),
          allocated-quantity: (+ (get allocated-quantity inventory-record) final-allocation)
        })
      )
      
      (map-set refugee-beneficiaries
        { beneficiary-id: beneficiary-id }
        (merge beneficiary-record {
          total-aid-received: (+ (get total-aid-received beneficiary-record) (* final-allocation (get cost-per-unit inventory-record)))
        })
      )
      
      (var-set total-aid-allocations (+ (var-get total-aid-allocations) u1))
      
      (ok final-allocation)
    )
  )
)

;; Confirms physical delivery of allocated resources to beneficiary
(define-public (confirm-aid-delivery 
  (beneficiary-id uint)
  (resource-category (string-ascii 9))
)
  (let ((allocation-record (unwrap! (map-get? aid-allocations { beneficiary-id: beneficiary-id, resource-category: resource-category }) ERR-REFUGEE-NOT-FOUND)))
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> beneficiary-id u0) ERR-INVALID-INPUT)
    (asserts! (is-supported-resource-type resource-category) ERR-INVALID-RESOURCE-TYPE)
    (asserts! (has-personnel-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    
    (ok (map-set aid-allocations
      { beneficiary-id: beneficiary-id, resource-category: resource-category }
      (merge allocation-record { distribution-status: "distributed" })
    ))
  )
)

;; Retrieves complete profile information for a registered beneficiary
(define-read-only (get-beneficiary-profile (beneficiary-id uint))
  (begin
    (asserts! (> beneficiary-id u0) ERR-INVALID-INPUT)
    (ok (map-get? refugee-beneficiaries { beneficiary-id: beneficiary-id }))
  )
)

;; Retrieves current inventory status for a specific resource category
(define-read-only (get-inventory-status (resource-category (string-ascii 9)))
  (begin
    (asserts! (is-supported-resource-type resource-category) ERR-INVALID-RESOURCE-TYPE)
    (ok (map-get? resource-inventory { resource-category: resource-category }))
  )
)

;; Retrieves allocation record for a specific beneficiary and resource
(define-read-only (get-allocation-record (beneficiary-id uint) (resource-category (string-ascii 9)))
  (begin
    (asserts! (> beneficiary-id u0) ERR-INVALID-INPUT)
    (asserts! (is-supported-resource-type resource-category) ERR-INVALID-RESOURCE-TYPE)
    (ok (map-get? aid-allocations { beneficiary-id: beneficiary-id, resource-category: resource-category }))
  )
)

;; Retrieves details of a specific donation transaction
(define-read-only (get-donation-record (donation-id uint))
  (begin
    (asserts! (> donation-id u0) ERR-INVALID-INPUT)
    (ok (map-get? donation-records { donation-id: donation-id }))
  )
)

;; Retrieves comprehensive system statistics and metrics
(define-read-only (get-system-statistics)
  (ok {
    total-donations: (var-get cumulative-donations),
    total-beneficiaries: (var-get registered-beneficiaries-count),
    total-allocations: (var-get total-aid-allocations),
    next-beneficiary-id: (var-get next-beneficiary-id),
    next-donation-id: (var-get next-donation-id),
    system-paused: (var-get system-paused)
  })
)

;; Checks if a principal has personnel authorization
(define-read-only (check-personnel-authorization (personnel-address principal))
  (begin
    (asserts! (is-valid-principal-address personnel-address) ERR-INVALID-INPUT)
    (ok (is-some (map-get? verified-personnel { personnel-address: personnel-address })))
  )
)

;; Retrieves list of all supported resource categories
(define-read-only (get-supported-resources)
  (ok supported-resource-types)
)

;; Checks current system operational status
(define-read-only (get-system-status)
  (ok (var-get system-paused))
)

;; Toggles system pause state for emergency maintenance
(define-public (toggle-system-pause)
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (ok (var-set system-paused (not (var-get system-paused))))
  )
)

;; Revokes personnel authorization for aid approval
(define-public (revoke-personnel-authorization (personnel-address principal))
  (begin
    (asserts! (verify-system-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal-address personnel-address) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? verified-personnel { personnel-address: personnel-address })) ERR-REFUGEE-NOT-FOUND)
    
    (ok (map-delete verified-personnel { personnel-address: personnel-address }))
  )
)