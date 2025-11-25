;; Port Management System (PMS) Smart Contract
;; A comprehensive blockchain-based system for managing maritime port operations including berth allocation,
;; vessel registration, cargo tracking, booking management, and role-based access control with complete audit trail

;; Error codes for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-BERTH-NOT-FOUND (err u101))
(define-constant ERR-BERTH-ALREADY-OCCUPIED (err u102))
(define-constant ERR-BERTH-NOT-OCCUPIED (err u103))
(define-constant ERR-INVALID-VESSEL-ID (err u104))
(define-constant ERR-VESSEL-ALREADY-EXISTS (err u105))
(define-constant ERR-VESSEL-NOT-FOUND (err u106))
(define-constant ERR-CARGO-NOT-FOUND (err u107))
(define-constant ERR-CARGO-ALREADY-EXISTS (err u108))
(define-constant ERR-INVALID-CARGO-STATUS (err u109))
(define-constant ERR-BERTH-ALREADY-EXISTS (err u110))
(define-constant ERR-INSUFFICIENT-BERTH-CAPACITY (err u111))
(define-constant ERR-INVALID-TIME-SLOT (err u112))
(define-constant ERR-BOOKING-NOT-FOUND (err u113))
(define-constant ERR-BOOKING-ALREADY-EXISTS (err u114))
(define-constant ERR-INVALID-BOOKING-STATUS (err u115))
(define-constant ERR-INVALID-INPUT (err u116))
(define-constant ERR-INVALID-DIMENSIONS (err u117))
(define-constant ERR-INVALID-FEE (err u118))
(define-constant ERR-INVALID-WEIGHT (err u119))
(define-constant ERR-INVALID-VOLUME (err u120))
(define-constant ERR-AUTHORITY-ALREADY-EXISTS (err u121))
(define-constant ERR-AUTHORITY-NOT-FOUND (err u122))

;; System configuration constants
(define-constant contract-owner tx-sender)
(define-constant max-berth-capacity u10000)
(define-constant min-booking-duration u1)
(define-constant max-booking-duration u168)
(define-constant max-dock-fee u1000000)
(define-constant max-dimensions u50000)
(define-constant max-weight u1000000000)
(define-constant max-volume u10000000)
(define-constant max-insurance-value u1000000000000)

;; Berth status constants
(define-constant berth-status-available u1)
(define-constant berth-status-occupied u2)
(define-constant berth-status-maintenance u3)

;; Vessel status constants
(define-constant vessel-status-docked u1)
(define-constant vessel-status-anchored u2)
(define-constant vessel-status-departed u3)

;; Cargo status constants
(define-constant cargo-status-pending u1)
(define-constant cargo-status-loading u2)
(define-constant cargo-status-loaded u3)
(define-constant cargo-status-unloading u4)
(define-constant cargo-status-unloaded u5)
(define-constant cargo-status-cleared u6)

;; Booking status constants
(define-constant booking-status-pending u1)
(define-constant booking-status-confirmed u2)
(define-constant booking-status-active u3)
(define-constant booking-status-completed u4)
(define-constant booking-status-cancelled u5)

;; Data maps for storing berth infrastructure
(define-map berth-registry
  { id: uint }
  {
    name: (string-ascii 50),
    max-capacity: uint,
    current-status: uint,
    assigned-vessel: (optional uint),
    hourly-fee: uint,
    classification: (string-ascii 20),
    water-depth: uint,
    length: uint,
    width: uint,
    created-at: uint,
    updated-at: uint
  }
)

;; Data maps for storing vessel information
(define-map vessel-registry
  { id: uint }
  {
    name: (string-ascii 100),
    imo-number: (string-ascii 20),
    owner: principal,
    classification: (string-ascii 30),
    length: uint,
    beam: uint,
    draft: uint,
    gross-tonnage: uint,
    status: uint,
    current-berth: (optional uint),
    arrival-time: (optional uint),
    departure-time: (optional uint),
    created-at: uint,
    updated-at: uint
  }
)

;; Data maps for storing cargo manifest
(define-map cargo-registry
  { id: uint }
  {
    description: (string-ascii 200),
    weight: uint,
    volume: uint,
    classification: (string-ascii 50),
    shipper: principal,
    consignee: principal,
    vessel-id: uint,
    status: uint,
    berth-location: (optional uint),
    customs-cleared: bool,
    insurance-value: uint,
    special-instructions: (string-ascii 300),
    created-at: uint,
    updated-at: uint
  }
)

;; Data maps for storing berth reservations
(define-map booking-registry
  { id: uint }
  {
    berth-id: uint,
    vessel-id: uint,
    booker: principal,
    start-time: uint,
    end-time: uint,
    total-fee: uint,
    status: uint,
    special-needs: (string-ascii 200),
    created-at: uint,
    updated-at: uint
  }
)

;; Data maps for storing port authority permissions
(define-map authority-registry
  { principal-addr: principal }
  {
    role: (string-ascii 50),
    permission-level: uint,
    is-active: bool,
    assigned-at: uint
  }
)

;; Data maps for storing operation audit logs
(define-map audit-log-registry
  { id: uint }
  {
    action-type: (string-ascii 50),
    entity-id: uint,
    entity-category: (string-ascii 20),
    performer: principal,
    action-details: (string-ascii 500),
    action-time: uint
  }
)

;; Counter variables for ID generation
(define-data-var berth-id-counter uint u1)
(define-data-var vessel-id-counter uint u1)
(define-data-var cargo-id-counter uint u1)
(define-data-var booking-id-counter uint u1)
(define-data-var audit-log-counter uint u1)
(define-data-var total-berths uint u0)
(define-data-var total-vessels uint u0)
(define-data-var total-cargo uint u0)
(define-data-var port-is-operational bool true)

;; Authorization and validation helper functions

;; Check if caller is the contract owner
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller has port authority status and is active
(define-private (is-authority)
  (match (map-get? authority-registry { principal-addr: tx-sender })
    authority-record (get is-active authority-record)
    false
  )
)

;; Check if caller has admin privileges (owner or active authority)
(define-private (is-admin)
  (or (is-owner) (is-authority))
)

;; Validation functions for constraints

;; Validate berth status code is valid
(define-private (valid-berth-status (status uint))
  (or (is-eq status berth-status-available)
      (is-eq status berth-status-occupied)
      (is-eq status berth-status-maintenance))
)

;; Validate vessel status code is valid
(define-private (valid-vessel-status (status uint))
  (or (is-eq status vessel-status-docked)
      (is-eq status vessel-status-anchored)
      (is-eq status vessel-status-departed))
)

;; Validate cargo status code is valid
(define-private (valid-cargo-status (status uint))
  (or (is-eq status cargo-status-pending)
      (is-eq status cargo-status-loading)
      (is-eq status cargo-status-loaded)
      (is-eq status cargo-status-unloading)
      (is-eq status cargo-status-unloaded)
      (is-eq status cargo-status-cleared))
)

;; Validate booking status code is valid
(define-private (valid-booking-status (status uint))
  (or (is-eq status booking-status-pending)
      (is-eq status booking-status-confirmed)
      (is-eq status booking-status-active)
      (is-eq status booking-status-completed)
      (is-eq status booking-status-cancelled))
)

;; Validate booking duration is within acceptable range
(define-private (valid-booking-time-range (start uint) (end uint))
  (let ((duration (- end start)))
    (and (>= duration min-booking-duration)
         (<= duration max-booking-duration)
         (> end start)))
)

;; Validate string is not empty
(define-private (valid-string (text (string-ascii 500)))
  (> (len text) u0)
)

;; Validate dimension is within acceptable range
(define-private (valid-dimension (value uint))
  (and (> value u0) (<= value max-dimensions))
)

;; Validate capacity is within acceptable range
(define-private (valid-capacity (value uint))
  (and (> value u0) (<= value max-berth-capacity))
)

;; Validate fee is within acceptable range
(define-private (valid-fee (value uint))
  (<= value max-dock-fee)
)

;; Validate weight is within acceptable range
(define-private (valid-weight (value uint))
  (and (> value u0) (<= value max-weight))
)

;; Validate volume is within acceptable range
(define-private (valid-volume (value uint))
  (and (> value u0) (<= value max-volume))
)

;; Validate insurance value is within acceptable range
(define-private (valid-insurance-value (value uint))
  (<= value max-insurance-value)
)

;; Validate ID is positive non-zero
(define-private (valid-id (value uint))
  (> value u0)
)

;; Validate permission level is positive
(define-private (valid-permission-level (value uint))
  (> value u0)
)

;; Validate principal is not the contract itself
(define-private (valid-principal (addr principal))
  (not (is-eq addr (as-contract tx-sender)))
)

;; Validate authority principal meets all requirements
(define-private (valid-authority-principal (addr principal))
  (and (not (is-eq addr contract-owner))
       (not (is-eq addr (as-contract tx-sender)))
       (valid-principal addr))
)

;; Utility functions

;; Get current blockchain timestamp
(define-private (get-current-block-time)
  block-height
)

;; Record operation in audit trail
(define-private (record-audit-log (action-type (string-ascii 50)) (entity-id uint) (entity-category (string-ascii 20)) (details (string-ascii 500)))
  (let ((log-id (var-get audit-log-counter)))
    (map-set audit-log-registry
      { id: log-id }
      {
        action-type: action-type,
        entity-id: entity-id,
        entity-category: entity-category,
        performer: tx-sender,
        action-details: details,
        action-time: (get-current-block-time)
      }
    )
    (var-set audit-log-counter (+ log-id u1))
    (ok log-id))
)

;; Berth management functions

;; Create new berth infrastructure
(define-public (create-berth (name (string-ascii 50)) (capacity uint) (hourly-fee uint) 
                           (class (string-ascii 20)) (depth uint) (length uint) (width uint))
  (let ((new-berth-id (var-get berth-id-counter)))
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-string name) ERR-INVALID-INPUT)
    (asserts! (valid-capacity capacity) ERR-INSUFFICIENT-BERTH-CAPACITY)
    (asserts! (valid-fee hourly-fee) ERR-INVALID-FEE)
    (asserts! (valid-string class) ERR-INVALID-INPUT)
    (asserts! (valid-dimension depth) ERR-INVALID-DIMENSIONS)
    (asserts! (valid-dimension length) ERR-INVALID-DIMENSIONS)
    (asserts! (valid-dimension width) ERR-INVALID-DIMENSIONS)
    (asserts! (is-none (map-get? berth-registry { id: new-berth-id })) ERR-BERTH-ALREADY-EXISTS)
    
    (map-set berth-registry
      { id: new-berth-id }
      {
        name: name,
        max-capacity: capacity,
        current-status: berth-status-available,
        assigned-vessel: none,
        hourly-fee: hourly-fee,
        classification: class,
        water-depth: depth,
        length: length,
        width: width,
        created-at: (get-current-block-time),
        updated-at: (get-current-block-time)
      }
    )
    
    (var-set berth-id-counter (+ new-berth-id u1))
    (var-set total-berths (+ (var-get total-berths) u1))
    
    (unwrap-panic (record-audit-log "CREATE-BERTH" new-berth-id "BERTH" "New berth created"))
    (ok new-berth-id))
)

;; Update berth status
(define-public (update-berth-status (berth-id uint) (new-status uint))
  (let ((berth-data (unwrap! (map-get? berth-registry { id: berth-id }) ERR-BERTH-NOT-FOUND)))
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (valid-berth-status new-status) ERR-INVALID-CARGO-STATUS)
    
    (map-set berth-registry
      { id: berth-id }
      (merge berth-data { current-status: new-status, updated-at: (get-current-block-time) })
    )
    
    (unwrap-panic (record-audit-log "UPDATE-BERTH-STATUS" berth-id "BERTH" "Berth status updated"))
    (ok true))
)

;; Assign berth to vessel
(define-public (assign-berth-to-vessel (berth-id uint) (vessel-id uint))
  (let ((berth-data (unwrap! (map-get? berth-registry { id: berth-id }) ERR-BERTH-NOT-FOUND))
        (vessel-data (unwrap! (map-get? vessel-registry { id: vessel-id }) ERR-VESSEL-NOT-FOUND)))
    
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (is-eq (get current-status berth-data) berth-status-available) ERR-BERTH-ALREADY-OCCUPIED)
    (asserts! (is-none (get current-berth vessel-data)) ERR-BERTH-ALREADY-OCCUPIED)
    
    (map-set berth-registry
      { id: berth-id }
      (merge berth-data {
        current-status: berth-status-occupied,
        assigned-vessel: (some vessel-id),
        updated-at: (get-current-block-time)
      })
    )
    
    (map-set vessel-registry
      { id: vessel-id }
      (merge vessel-data {
        status: vessel-status-docked,
        current-berth: (some berth-id),
        arrival-time: (some (get-current-block-time)),
        updated-at: (get-current-block-time)
      })
    )
    
    (unwrap-panic (record-audit-log "ASSIGN-BERTH" berth-id "BERTH" "Berth assigned to vessel"))
    (ok true))
)

;; Release berth from vessel
(define-public (release-berth-from-vessel (berth-id uint))
  (let ((berth-data (unwrap! (map-get? berth-registry { id: berth-id }) ERR-BERTH-NOT-FOUND))
        (vessel-id (unwrap! (get assigned-vessel berth-data) ERR-BERTH-NOT-OCCUPIED)))
    
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (is-eq (get current-status berth-data) berth-status-occupied) ERR-BERTH-NOT-OCCUPIED)
    
    (let ((vessel-data (unwrap! (map-get? vessel-registry { id: vessel-id }) ERR-VESSEL-NOT-FOUND)))
      (map-set berth-registry
        { id: berth-id }
        (merge berth-data {
          current-status: berth-status-available,
          assigned-vessel: none,
          updated-at: (get-current-block-time)
        })
      )
      
      (map-set vessel-registry
        { id: vessel-id }
        (merge vessel-data {
          status: vessel-status-departed,
          current-berth: none,
          departure-time: (some (get-current-block-time)),
          updated-at: (get-current-block-time)
        })
      )
      
      (unwrap-panic (record-audit-log "RELEASE-BERTH" berth-id "BERTH" "Berth released from vessel"))
      (ok true)))
)

;; Vessel management functions

;; Register new vessel in system
(define-public (register-vessel (name (string-ascii 100)) (imo (string-ascii 20)) (class (string-ascii 30))
                               (length uint) (beam uint) (draft uint) (tonnage uint))
  (let ((new-vessel-id (var-get vessel-id-counter)))
    (asserts! (valid-string name) ERR-INVALID-INPUT)
    (asserts! (valid-string imo) ERR-INVALID-INPUT)
    (asserts! (valid-string class) ERR-INVALID-INPUT)
    (asserts! (valid-dimension length) ERR-INVALID-DIMENSIONS)
    (asserts! (valid-dimension beam) ERR-INVALID-DIMENSIONS)
    (asserts! (valid-dimension draft) ERR-INVALID-DIMENSIONS)
    (asserts! (> tonnage u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? vessel-registry { id: new-vessel-id })) ERR-VESSEL-ALREADY-EXISTS)
    
    (map-set vessel-registry
      { id: new-vessel-id }
      {
        name: name,
        imo-number: imo,
        owner: tx-sender,
        classification: class,
        length: length,
        beam: beam,
        draft: draft,
        gross-tonnage: tonnage,
        status: vessel-status-anchored,
        current-berth: none,
        arrival-time: none,
        departure-time: none,
        created-at: (get-current-block-time),
        updated-at: (get-current-block-time)
      }
    )
    
    (var-set vessel-id-counter (+ new-vessel-id u1))
    (var-set total-vessels (+ (var-get total-vessels) u1))
    
    (unwrap-panic (record-audit-log "REGISTER-VESSEL" new-vessel-id "VESSEL" "New vessel registered"))
    (ok new-vessel-id))
)

;; Update vessel status
(define-public (update-vessel-status (vessel-id uint) (new-status uint))
  (let ((vessel-data (unwrap! (map-get? vessel-registry { id: vessel-id }) ERR-VESSEL-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get owner vessel-data)) (is-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (valid-vessel-status new-status) ERR-INVALID-CARGO-STATUS)
    
    (map-set vessel-registry
      { id: vessel-id }
      (merge vessel-data { status: new-status, updated-at: (get-current-block-time) })
    )
    
    (unwrap-panic (record-audit-log "UPDATE-VESSEL-STATUS" vessel-id "VESSEL" "Vessel status updated"))
    (ok true))
)

;; Cargo management functions

;; Create cargo manifest entry
(define-public (create-cargo (desc (string-ascii 200)) (wt uint) (vol uint) (class (string-ascii 50))
                           (receiver principal) (vessel-id uint) (insurance uint) 
                           (instructions (string-ascii 300)))
  (let ((new-cargo-id (var-get cargo-id-counter)))
    (asserts! (valid-string desc) ERR-INVALID-INPUT)
    (asserts! (valid-weight wt) ERR-INVALID-WEIGHT)
    (asserts! (valid-volume vol) ERR-INVALID-VOLUME)
    (asserts! (valid-string class) ERR-INVALID-INPUT)
    (asserts! (valid-principal receiver) ERR-INVALID-INPUT)
    (asserts! (valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (valid-insurance-value insurance) ERR-INVALID-INPUT)
    (asserts! (valid-string instructions) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? vessel-registry { id: vessel-id })) ERR-VESSEL-NOT-FOUND)
    (asserts! (is-none (map-get? cargo-registry { id: new-cargo-id })) ERR-CARGO-ALREADY-EXISTS)
    
    (map-set cargo-registry
      { id: new-cargo-id }
      {
        description: desc,
        weight: wt,
        volume: vol,
        classification: class,
        shipper: tx-sender,
        consignee: receiver,
        vessel-id: vessel-id,
        status: cargo-status-pending,
        berth-location: none,
        customs-cleared: false,
        insurance-value: insurance,
        special-instructions: instructions,
        created-at: (get-current-block-time),
        updated-at: (get-current-block-time)
      }
    )
    
    (var-set cargo-id-counter (+ new-cargo-id u1))
    (var-set total-cargo (+ (var-get total-cargo) u1))
    
    (unwrap-panic (record-audit-log "CREATE-CARGO" new-cargo-id "CARGO" "New cargo entry created"))
    (ok new-cargo-id))
)

;; Update cargo status
(define-public (update-cargo-status (cargo-id uint) (new-status uint))
  (let ((cargo-data (unwrap! (map-get? cargo-registry { id: cargo-id }) ERR-CARGO-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get shipper cargo-data)) 
                  (is-eq tx-sender (get consignee cargo-data)) 
                  (is-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id cargo-id) ERR-INVALID-INPUT)
    (asserts! (valid-cargo-status new-status) ERR-INVALID-CARGO-STATUS)
    
    (map-set cargo-registry
      { id: cargo-id }
      (merge cargo-data { status: new-status, updated-at: (get-current-block-time) })
    )
    
    (unwrap-panic (record-audit-log "UPDATE-CARGO-STATUS" cargo-id "CARGO" "Cargo status updated"))
    (ok true))
)

;; Clear cargo through customs
(define-public (clear-customs-for-cargo (cargo-id uint))
  (let ((cargo-data (unwrap! (map-get? cargo-registry { id: cargo-id }) ERR-CARGO-NOT-FOUND)))
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id cargo-id) ERR-INVALID-INPUT)
    
    (map-set cargo-registry
      { id: cargo-id }
      (merge cargo-data { customs-cleared: true, updated-at: (get-current-block-time) })
    )
    
    (unwrap-panic (record-audit-log "CLEAR-CUSTOMS" cargo-id "CARGO" "Cargo cleared through customs"))
    (ok true))
)

;; Booking management functions

;; Create berth reservation
(define-public (create-berth-booking (berth-id uint) (vessel-id uint) (start-time uint) 
                                    (end-time uint) (requirements (string-ascii 200)))
  (let ((new-booking-id (var-get booking-id-counter))
        (berth-data (unwrap! (map-get? berth-registry { id: berth-id }) ERR-BERTH-NOT-FOUND))
        (vessel-data (unwrap! (map-get? vessel-registry { id: vessel-id }) ERR-VESSEL-NOT-FOUND)))
    
    (asserts! (valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (valid-booking-time-range start-time end-time) ERR-INVALID-TIME-SLOT)
    (asserts! (> start-time (get-current-block-time)) ERR-INVALID-TIME-SLOT)
    (asserts! (valid-string requirements) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? booking-registry { id: new-booking-id })) ERR-BOOKING-ALREADY-EXISTS)
    
    (let ((duration (- end-time start-time))
          (total-fee (* duration (get hourly-fee berth-data))))
      
      (map-set booking-registry
        { id: new-booking-id }
        {
          berth-id: berth-id,
          vessel-id: vessel-id,
          booker: tx-sender,
          start-time: start-time,
          end-time: end-time,
          total-fee: total-fee,
          status: booking-status-pending,
          special-needs: requirements,
          created-at: (get-current-block-time),
          updated-at: (get-current-block-time)
        }
      )
      
      (var-set booking-id-counter (+ new-booking-id u1))
      
      (unwrap-panic (record-audit-log "CREATE-BOOKING" new-booking-id "BOOKING" "New berth booking created"))
      (ok new-booking-id)))
)

;; Update booking status
(define-public (update-booking-status (booking-id uint) (new-status uint))
  (let ((booking-data (unwrap! (map-get? booking-registry { id: booking-id }) ERR-BOOKING-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get booker booking-data)) (is-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id booking-id) ERR-INVALID-INPUT)
    (asserts! (valid-booking-status new-status) ERR-INVALID-BOOKING-STATUS)
    
    (map-set booking-registry
      { id: booking-id }
      (merge booking-data { status: new-status, updated-at: (get-current-block-time) })
    )
    
    (unwrap-panic (record-audit-log "UPDATE-BOOKING-STATUS" booking-id "BOOKING" "Booking status updated"))
    (ok true))
)

;; Authority management functions

;; Add port authority with permissions
(define-public (add-port-authority (authority principal) (role (string-ascii 50)) (permission uint))
  (begin
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-authority-principal authority) ERR-INVALID-INPUT)
    (asserts! (valid-string role) ERR-INVALID-INPUT)
    (asserts! (valid-permission-level permission) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? authority-registry { principal-addr: authority })) ERR-AUTHORITY-ALREADY-EXISTS)
    
    (map-set authority-registry
      { principal-addr: authority }
      {
        role: role,
        permission-level: permission,
        is-active: true,
        assigned-at: (get-current-block-time)
      }
    )
    
    (unwrap-panic (record-audit-log "ADD-AUTHORITY" u0 "AUTHORITY" "New port authority added"))
    (ok true))
)

;; Remove port authority access
(define-public (remove-port-authority (authority principal))
  (begin
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-authority-principal authority) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? authority-registry { principal-addr: authority })) ERR-AUTHORITY-NOT-FOUND)
    
    (map-delete authority-registry { principal-addr: authority })
    
    (unwrap-panic (record-audit-log "REMOVE-AUTHORITY" u0 "AUTHORITY" "Port authority removed"))
    (ok true))
)

;; Update port authority active status
(define-public (update-authority-active-status (authority principal) (is-active bool))
  (let ((authority-data (unwrap! (map-get? authority-registry { principal-addr: authority }) ERR-AUTHORITY-NOT-FOUND)))
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-authority-principal authority) ERR-INVALID-INPUT)
    
    (map-set authority-registry
      { principal-addr: authority }
      (merge authority-data { is-active: is-active })
    )
    
    (unwrap-panic (record-audit-log "UPDATE-AUTHORITY-STATUS" u0 "AUTHORITY" "Port authority status updated"))
    (ok true))
)

;; Port control functions

;; Set port operational status
(define-public (set-port-operational-status (status bool))
  (begin
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set port-is-operational status)
    (unwrap-panic (record-audit-log "SET-OPERATIONAL" u0 "PORT" "Port operational status changed"))
    (ok true))
)

;; Pause all port operations (emergency)
(define-public (pause-all-port-operations)
  (begin
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set port-is-operational false)
    (unwrap-panic (record-audit-log "PAUSE-OPERATIONS" u0 "PORT" "Port operations paused"))
    (ok true))
)

;; Resume all port operations
(define-public (resume-all-port-operations)
  (begin
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set port-is-operational true)
    (unwrap-panic (record-audit-log "RESUME-OPERATIONS" u0 "PORT" "Port operations resumed"))
    (ok true))
)

;; Emergency berth release
(define-public (emergency-release-berth-from-use (berth-id uint))
  (let ((berth-data (unwrap! (map-get? berth-registry { id: berth-id }) ERR-BERTH-NOT-FOUND)))
    (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (valid-id berth-id) ERR-INVALID-INPUT)
    
    (map-set berth-registry
      { id: berth-id }
      (merge berth-data {
        current-status: berth-status-available,
        assigned-vessel: none,
        updated-at: (get-current-block-time)
      })
    )
    
    (unwrap-panic (record-audit-log "EMERGENCY-RELEASE" berth-id "BERTH" "Emergency berth release"))
    (ok true))
)

;; Read-only query functions

;; Get berth details
(define-read-only (get-berth-details (berth-id uint))
  (map-get? berth-registry { id: berth-id })
)

;; Get vessel details
(define-read-only (get-vessel-details (vessel-id uint))
  (map-get? vessel-registry { id: vessel-id })
)

;; Get cargo details
(define-read-only (get-cargo-details (cargo-id uint))
  (map-get? cargo-registry { id: cargo-id })
)

;; Get booking details
(define-read-only (get-booking-details (booking-id uint))
  (map-get? booking-registry { id: booking-id })
)

;; Get authority details
(define-read-only (get-authority-details (authority principal))
  (map-get? authority-registry { principal-addr: authority })
)

;; Get audit log entry
(define-read-only (get-audit-log-entry (log-id uint))
  (map-get? audit-log-registry { id: log-id })
)

;; Get comprehensive port statistics
(define-read-only (get-port-operational-stats)
  {
    total-berths: (var-get total-berths),
    total-vessels: (var-get total-vessels),
    total-cargo-entries: (var-get total-cargo),
    is-operational: (var-get port-is-operational),
    next-berth-id: (var-get berth-id-counter),
    next-vessel-id: (var-get vessel-id-counter),
    next-cargo-id: (var-get cargo-id-counter),
    next-booking-id: (var-get booking-id-counter),
    total-audit-logs: (var-get audit-log-counter)
  }
)

;; Check if berth is available
(define-read-only (is-berth-available-for-use (berth-id uint))
  (match (map-get? berth-registry { id: berth-id })
    berth-record (is-eq (get current-status berth-record) berth-status-available)
    false
  )
)

;; Check if principal is authorized
(define-read-only (is-principal-authorized (addr principal))
  (or (is-eq addr contract-owner)
      (match (map-get? authority-registry { principal-addr: addr })
        authority-record (get is-active authority-record)
        false))
)

;; Get berth occupancy status
(define-read-only (get-berth-occupancy-info (berth-id uint))
  (match (map-get? berth-registry { id: berth-id })
    berth-data {
      berth-id: berth-id,
      status: (get current-status berth-data),
      assigned-vessel: (get assigned-vessel berth-data),
      is-occupied: (is-eq (get current-status berth-data) berth-status-occupied)
    }
    { berth-id: berth-id, status: u0, assigned-vessel: none, is-occupied: false }
  )
)

;; Get vessel location and berth info
(define-read-only (get-vessel-berth-assignment (vessel-id uint))
  (match (map-get? vessel-registry { id: vessel-id })
    vessel-data {
      vessel-id: vessel-id,
      status: (get status vessel-data),
      current-berth: (get current-berth vessel-data),
      is-at-berth: (is-eq (get status vessel-data) vessel-status-docked)
    }
    { vessel-id: vessel-id, status: u0, current-berth: none, is-at-berth: false }
  )
)

;; Get cargo summary
(define-read-only (get-cargo-status-summary (cargo-id uint))
  (match (map-get? cargo-registry { id: cargo-id })
    cargo-data {
      cargo-id: cargo-id,
      vessel-id: (get vessel-id cargo-data),
      status: (get status cargo-data),
      customs-cleared: (get customs-cleared cargo-data),
      weight: (get weight cargo-data),
      volume: (get volume cargo-data)
    }
    { cargo-id: cargo-id, vessel-id: u0, status: u0, customs-cleared: false, weight: u0, volume: u0 }
  )
)