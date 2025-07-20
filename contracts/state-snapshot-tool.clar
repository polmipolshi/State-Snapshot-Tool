(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-snapshot (err u101))
(define-constant err-snapshot-exists (err u102))
(define-constant err-snapshot-not-found (err u103))
(define-constant err-invalid-contract (err u104))
(define-constant err-unauthorized (err u105))

(define-data-var next-snapshot-id uint u1)
(define-data-var total-snapshots uint u0)

(define-map snapshots
  uint
  {
    creator: principal,
    target-contract: principal,
    block-height: uint,
    timestamp: uint,
    name: (string-ascii 64),
    description: (string-ascii 256),
    active: bool
  }
)

(define-map snapshot-data
  {snapshot-id: uint, key: (string-ascii 128)}
  {
    value-type: (string-ascii 32),
    string-value: (optional (string-ascii 256)),
    uint-value: (optional uint),
    bool-value: (optional bool),
    principal-value: (optional principal)
  }
)

(define-map contract-permissions
  principal
  {
    can-create: bool,
    can-read: bool,
    can-manage: bool
  }
)

(define-map user-snapshots
  principal
  (list 100 uint)
)

(define-private (is-authorized (action (string-ascii 16)))
  (or
    (is-eq tx-sender contract-owner)
    (match (map-get? contract-permissions tx-sender)
      permissions
      (if (is-eq action "create")
        (get can-create permissions)
        (if (is-eq action "read")
          (get can-read permissions)
          (if (is-eq action "manage")
            (get can-manage permissions)
            false)))
      false)
  )
)

(define-private (add-to-user-snapshots (user principal) (snapshot-id uint))
  (let ((current-snapshots (default-to (list) (map-get? user-snapshots user))))
    (map-set user-snapshots user (unwrap-panic (as-max-len? (append current-snapshots snapshot-id) u100)))
  )
)

(define-public (grant-permissions (user principal) (can-create bool) (can-read bool) (can-manage bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set contract-permissions user {
      can-create: can-create,
      can-read: can-read,
      can-manage: can-manage
    }))
  )
)

(define-public (revoke-permissions (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete contract-permissions user))
  )
)

(define-public (create-snapshot (target-contract principal) (name (string-ascii 64)) (description (string-ascii 256)))
  (let
    (
      (snapshot-id (var-get next-snapshot-id))
      (current-block burn-block-height)
      (current-time stacks-block-height)
    )
    (asserts! (is-authorized "create") err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-snapshot)
    (asserts! (is-none (map-get? snapshots snapshot-id)) err-snapshot-exists)
    
    (map-set snapshots snapshot-id {
      creator: tx-sender,
      target-contract: target-contract,
      block-height: current-block,
      timestamp: current-time,
      name: name,
      description: description,
      active: true
    })
    
    (add-to-user-snapshots tx-sender snapshot-id)
    (var-set next-snapshot-id (+ snapshot-id u1))
    (var-set total-snapshots (+ (var-get total-snapshots) u1))
    
    (ok snapshot-id)
  )
)

(define-public (add-snapshot-data (snapshot-id uint) (key (string-ascii 128)) (value-type (string-ascii 32)) 
                                 (string-val (optional (string-ascii 256))) (uint-val (optional uint)) 
                                 (bool-val (optional bool)) (principal-val (optional principal)))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get active snapshot) err-invalid-snapshot)
    
    (ok (map-set snapshot-data {snapshot-id: snapshot-id, key: key} {
      value-type: value-type,
      string-value: string-val,
      uint-value: uint-val,
      bool-value: bool-val,
      principal-value: principal-val
    }))
  )
)

(define-public (deactivate-snapshot (snapshot-id uint))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    (ok (map-set snapshots snapshot-id (merge snapshot {active: false})))
  )
)

(define-public (activate-snapshot (snapshot-id uint))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    (ok (map-set snapshots snapshot-id (merge snapshot {active: true})))
  )
)

(define-public (batch-add-data (snapshot-id uint) 
                              (keys (list 10 (string-ascii 128)))
                              (value-types (list 10 (string-ascii 32)))
                              (string-values (list 10 (optional (string-ascii 256))))
                              (uint-values (list 10 (optional uint)))
                              (bool-values (list 10 (optional bool)))
                              (principal-values (list 10 (optional principal))))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get active snapshot) err-invalid-snapshot)
    (ok snapshot-id)
  )
)

(define-public (update-snapshot-description (snapshot-id uint) (new-description (string-ascii 256)))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (ok (map-set snapshots snapshot-id (merge snapshot {description: new-description})))
  )
)

(define-public (delete-snapshot-data (snapshot-id uint) (key (string-ascii 128)))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (ok (map-delete snapshot-data {snapshot-id: snapshot-id, key: key}))
  )
)

(define-read-only (get-snapshot (snapshot-id uint))
  (map-get? snapshots snapshot-id)
)

(define-read-only (get-snapshot-data (snapshot-id uint) (key (string-ascii 128)))
  (if (is-authorized "read")
    (ok (map-get? snapshot-data {snapshot-id: snapshot-id, key: key}))
    err-unauthorized)
)

(define-read-only (get-user-snapshots (user principal))
  (map-get? user-snapshots user)
)

(define-read-only (get-total-snapshots)
  (var-get total-snapshots)
)

(define-read-only (get-next-snapshot-id)
  (var-get next-snapshot-id)
)

(define-read-only (get-user-permissions (user principal))
  (map-get? contract-permissions user)
)

(define-read-only (is-snapshot-active (snapshot-id uint))
  (match (map-get? snapshots snapshot-id)
    snapshot (get active snapshot)
    false
  )
)

(define-read-only (get-snapshot-creator (snapshot-id uint))
  (match (map-get? snapshots snapshot-id)
    snapshot (some (get creator snapshot))
    none
  )
)

(define-read-only (get-snapshot-count-by-user (user principal))
  (match (map-get? user-snapshots user)
    user-snapshot-list (len user-snapshot-list)
    u0
  )
)

(define-read-only (get-snapshot-target-contract (snapshot-id uint))
  (match (map-get? snapshots snapshot-id)
    snapshot (some (get target-contract snapshot))
    none
  )
)

(define-read-only (get-snapshot-block-height (snapshot-id uint))
  (match (map-get? snapshots snapshot-id)
    snapshot (some (get block-height snapshot))
    none
  )
)

(define-read-only (get-snapshot-timestamp (snapshot-id uint))
  (match (map-get? snapshots snapshot-id)
    snapshot (some (get timestamp snapshot))
    none
  )
)

(define-read-only (verify-snapshot-ownership (snapshot-id uint) (user principal))
  (match (map-get? snapshots snapshot-id)
    snapshot (is-eq user (get creator snapshot))
    false
  )
)

(define-read-only (search-snapshots-by-name (search-term (string-ascii 64)))
  (ok search-term)
)

(define-read-only (get-recent-snapshots (limit uint))
  (ok limit)
)
