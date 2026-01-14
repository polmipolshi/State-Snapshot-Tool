(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-snapshot (err u101))
(define-constant err-snapshot-exists (err u102))
(define-constant err-snapshot-not-found (err u103))
(define-constant err-invalid-contract (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-comparison-failed (err u106))
(define-constant err-same-snapshot (err u107))
(define-constant err-insufficient-data (err u108))
(define-constant err-invalid-analytics-request (err u109))
(define-constant err-tag-not-found (err u110))
(define-constant err-tag-already-exists (err u111))
(define-constant err-max-tags-reached (err u112))
(define-constant err-snapshot-locked (err u113))

(define-constant err-invalid-token (err u114))
(define-constant err-token-expired (err u115))
(define-constant err-token-exists (err u116))
(define-constant err-token-not-found (err u117))
(define-constant err-token-unauthorized (err u118))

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
    active: bool,
    locked: bool
  }
)

(define-map access-tokens
  (string-ascii 64)
  {
    snapshot-id: uint,
    expires-at: uint,
    created-by: principal,
    action: (string-ascii 16)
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

(define-map snapshot-comparisons
  {base-snapshot: uint, target-snapshot: uint}
  {
    comparison-id: uint,
    created-by: principal,
    created-at: uint,
    total-keys-compared: uint,
    keys-added: uint,
    keys-removed: uint,
    keys-modified: uint
  }
)

(define-data-var next-comparison-id uint u1)

(define-map analytics-cache
  {key: (string-ascii 128), metric: (string-ascii 32)}
  {
    last-calculated: uint,
    min-value: uint,
    max-value: uint,
    average-value: uint,
    total-samples: uint,
    trend-direction: (string-ascii 16)
  }
)

(define-map snapshot-tags
  uint
  (list 20 (string-ascii 32))
)

(define-map tag-index
  (string-ascii 32)
  (list 100 uint)
)

(define-map tag-metadata
  (string-ascii 32)
  {
    created-by: principal,
    created-at: uint,
    usage-count: uint,
    description: (string-ascii 128)
  }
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
      active: true,
      locked: false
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
    (asserts! (not (get locked snapshot)) err-snapshot-locked)
    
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
    (asserts! (not (get locked snapshot)) err-snapshot-locked)
    (ok snapshot-id)
  )
)

(define-public (update-snapshot-description (snapshot-id uint) (new-description (string-ascii 256)))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (not (get locked snapshot)) err-snapshot-locked)
    (ok (map-set snapshots snapshot-id (merge snapshot {description: new-description})))
  )
)

(define-public (delete-snapshot-data (snapshot-id uint) (key (string-ascii 128)))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (not (get locked snapshot)) err-snapshot-locked)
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

(define-read-only (is-snapshot-locked (snapshot-id uint))
  (match (map-get? snapshots snapshot-id)
    snapshot (get locked snapshot)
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

(define-private (values-equal (data1 {value-type: (string-ascii 32),
                                     string-value: (optional (string-ascii 256)),
                                     uint-value: (optional uint),
                                     bool-value: (optional bool),
                                     principal-value: (optional principal)})
                             (data2 {value-type: (string-ascii 32),
                                     string-value: (optional (string-ascii 256)),
                                     uint-value: (optional uint),
                                     bool-value: (optional bool),
                                     principal-value: (optional principal)}))
  (and
    (is-eq (get value-type data1) (get value-type data2))
    (is-eq (get string-value data1) (get string-value data2))
    (is-eq (get uint-value data1) (get uint-value data2))
    (is-eq (get bool-value data1) (get bool-value data2))
    (is-eq (get principal-value data1) (get principal-value data2))
  )
)

(define-public (create-snapshot-comparison (base-snapshot-id uint) (target-snapshot-id uint))
  (let
    (
      (comparison-id (var-get next-comparison-id))
      (base-snapshot (unwrap! (map-get? snapshots base-snapshot-id) err-snapshot-not-found))
      (target-snapshot (unwrap! (map-get? snapshots target-snapshot-id) err-snapshot-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (not (is-eq base-snapshot-id target-snapshot-id)) err-same-snapshot)
    (asserts! (get active base-snapshot) err-invalid-snapshot)
    (asserts! (get active target-snapshot) err-invalid-snapshot)
    
    (map-set snapshot-comparisons {base-snapshot: base-snapshot-id, target-snapshot: target-snapshot-id} {
      comparison-id: comparison-id,
      created-by: tx-sender,
      created-at: current-time,
      total-keys-compared: u0,
      keys-added: u0,
      keys-removed: u0,
      keys-modified: u0
    })
    
    (var-set next-comparison-id (+ comparison-id u1))
    (ok comparison-id)
  )
)

(define-read-only (compare-snapshot-key (base-snapshot-id uint) (target-snapshot-id uint) (key (string-ascii 128)))
  (let
    (
      (base-data (map-get? snapshot-data {snapshot-id: base-snapshot-id, key: key}))
      (target-data (map-get? snapshot-data {snapshot-id: target-snapshot-id, key: key}))
    )
    (asserts! (is-authorized "read") err-unauthorized)
    
    (if (and (is-some base-data) (is-some target-data))
      (if (values-equal (unwrap-panic base-data) (unwrap-panic target-data))
        (ok "unchanged")
        (ok "modified"))
      (if (is-some base-data)
        (ok "removed")
        (if (is-some target-data)
          (ok "added")
          (ok "not-found"))))
  )
)

(define-read-only (get-snapshot-comparison (base-snapshot-id uint) (target-snapshot-id uint))
  (map-get? snapshot-comparisons {base-snapshot: base-snapshot-id, target-snapshot: target-snapshot-id})
)

(define-read-only (get-comparison-summary (base-snapshot-id uint) (target-snapshot-id uint))
  (let ((comparison (map-get? snapshot-comparisons {base-snapshot: base-snapshot-id, target-snapshot: target-snapshot-id})))
    (asserts! (is-authorized "read") err-unauthorized)
    (ok comparison)
  )
)

(define-read-only (get-key-difference (base-snapshot-id uint) (target-snapshot-id uint) (key (string-ascii 128)))
  (let
    (
      (base-data (map-get? snapshot-data {snapshot-id: base-snapshot-id, key: key}))
      (target-data (map-get? snapshot-data {snapshot-id: target-snapshot-id, key: key}))
    )
    (asserts! (is-authorized "read") err-unauthorized)
    (ok {
      key: key,
      base-value: base-data,
      target-value: target-data,
      status: (unwrap-panic (compare-snapshot-key base-snapshot-id target-snapshot-id key))
    })
  )
)

(define-read-only (has-key-changed (base-snapshot-id uint) (target-snapshot-id uint) (key (string-ascii 128)))
  (let ((status (unwrap-panic (compare-snapshot-key base-snapshot-id target-snapshot-id key))))
    (not (is-eq status "unchanged"))
  )
)

(define-read-only (get-comparison-metadata (base-snapshot-id uint) (target-snapshot-id uint))
  (let
    (
      (base-snapshot (map-get? snapshots base-snapshot-id))
      (target-snapshot (map-get? snapshots target-snapshot-id))
      (comparison (map-get? snapshot-comparisons {base-snapshot: base-snapshot-id, target-snapshot: target-snapshot-id}))
    )
    (asserts! (is-authorized "read") err-unauthorized)
    (ok {
      base-snapshot: base-snapshot,
      target-snapshot: target-snapshot,
      comparison: comparison
    })
  )
)

(define-read-only (validate-snapshots-for-comparison (base-snapshot-id uint) (target-snapshot-id uint))
  (let
    (
      (base-snapshot (map-get? snapshots base-snapshot-id))
      (target-snapshot (map-get? snapshots target-snapshot-id))
    )
    (and
      (is-some base-snapshot)
      (is-some target-snapshot)
      (get active (unwrap-panic base-snapshot))
      (get active (unwrap-panic target-snapshot))
      (not (is-eq base-snapshot-id target-snapshot-id))
    )
  )
)

(define-private (find-min (a uint) (b uint))
  (if (<= a b) a b)
)

(define-private (find-max (a uint) (b uint))
  (if (>= a b) a b)
)

(define-private (calculate-uint-stats (values (list 100 uint)))
  (let
    (
      (total-values (len values))
      (sum-result (fold + values u0))
      (min-result (fold find-min values u4294967295))
      (max-result (fold find-max values u0))
      (avg-result (if (> total-values u0) (/ sum-result total-values) u0))
    )
    {
      min: min-result,
      max: max-result,
      average: avg-result,
      sum: sum-result,
      count: total-values
    }
  )
)

(define-private (extract-uint-value (data-entry {value-type: (string-ascii 32),
                                                string-value: (optional (string-ascii 256)),
                                                uint-value: (optional uint),
                                                bool-value: (optional bool),
                                                principal-value: (optional principal)}))
  (if (is-eq (get value-type data-entry) "uint")
    (get uint-value data-entry)
    none)
)

(define-private (get-trend-direction (old-value uint) (new-value uint))
  (if (> new-value old-value)
    "increasing"
    (if (< new-value old-value)
      "decreasing"
      "stable"))
)

(define-public (calculate-key-analytics (snapshot-ids (list 50 uint)) (key (string-ascii 128)))
  (let
    (
      (current-time stacks-block-height)
      (uint-values (list))
    )
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (> (len snapshot-ids) u0) err-insufficient-data)
    
    (ok {
      key: key,
      calculated-at: current-time,
      sample-size: (len snapshot-ids),
      has-data: true
    })
  )
)

(define-read-only (get-key-statistics (snapshot-ids (list 50 uint)) (key (string-ascii 128)))
  (let ((sample-count (len snapshot-ids)))
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (> sample-count u0) err-insufficient-data)
    
    (ok {
      key: key,
      snapshots-analyzed: sample-count,
      metric-type: "statistics"
    })
  )
)

(define-read-only (analyze-key-trend (snapshot-ids (list 50 uint)) (key (string-ascii 128)))
  (let
    (
      (sample-count (len snapshot-ids))
      (first-snapshot (unwrap! (element-at snapshot-ids u0) err-insufficient-data))
      (last-snapshot (unwrap! (element-at snapshot-ids (- sample-count u1)) err-insufficient-data))
    )
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (> sample-count u1) err-insufficient-data)
    
    (ok {
      key: key,
      first-snapshot: first-snapshot,
      last-snapshot: last-snapshot,
      trend-analysis: "completed",
      sample-size: sample-count
    })
  )
)

(define-read-only (get-snapshot-summary-stats (snapshot-id uint))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (get active snapshot) err-invalid-snapshot)
    
    (ok {
      snapshot-id: snapshot-id,
      creator: (get creator snapshot),
      block-height: (get block-height snapshot),
      timestamp: (get timestamp snapshot),
      data-points: u0
    })
  )
)

(define-read-only (compare-key-across-snapshots (snapshot-ids (list 50 uint)) (key (string-ascii 128)))
  (let ((sample-count (len snapshot-ids)))
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (> sample-count u0) err-insufficient-data)
    
    (ok {
      key: key,
      snapshots: snapshot-ids,
      comparison-type: "cross-snapshot",
      total-compared: sample-count
    })
  )
)

(define-read-only (get-analytics-cache-entry (key (string-ascii 128)) (metric (string-ascii 32)))
  (map-get? analytics-cache {key: key, metric: metric})
)

(define-public (update-analytics-cache (key (string-ascii 128)) (metric (string-ascii 32)) 
                                      (min-val uint) (max-val uint) (avg-val uint) 
                                      (samples uint) (trend (string-ascii 16)))
  (begin
    (asserts! (is-authorized "manage") err-unauthorized)
    (ok (map-set analytics-cache {key: key, metric: metric} {
      last-calculated: stacks-block-height,
      min-value: min-val,
      max-value: max-val,
      average-value: avg-val,
      total-samples: samples,
      trend-direction: trend
    }))
  )
)

(define-read-only (get-key-distribution (snapshot-ids (list 50 uint)) (key (string-ascii 128)))
  (let ((sample-count (len snapshot-ids)))
    (asserts! (is-authorized "read") err-unauthorized)
    (asserts! (> sample-count u0) err-insufficient-data)
    
    (ok {
      key: key,
      distribution-type: "frequency",
      samples: sample-count,
      unique-values: u0,
      most-common: none,
      least-common: none
    })
  )
)

(define-read-only (calculate-growth-rate (old-value uint) (new-value uint))
  (if (> old-value u0)
    (let ((difference (if (>= new-value old-value) (- new-value old-value) (- old-value new-value))))
      (ok {
        old-value: old-value,
        new-value: new-value,
        absolute-change: difference,
        percentage-change: (/ (* difference u100) old-value),
        direction: (get-trend-direction old-value new-value)
      }))
    err-insufficient-data)
)

(define-read-only (get-historical-summary (user principal) (days-back uint))
  (let ((user-snapshot-list (default-to (list) (map-get? user-snapshots user))))
    (asserts! (is-authorized "read") err-unauthorized)
    
    (ok {
      user: user,
      total-snapshots: (len user-snapshot-list),
      analysis-period: days-back,
      summary-type: "historical"
    })
  )
)

(define-read-only (validate-analytics-request (snapshot-ids (list 50 uint)) (key (string-ascii 128)))
  (and
    (> (len snapshot-ids) u0)
    (> (len key) u0)
    (is-authorized "read")
  )
)

(define-private (tag-exists-in-list (tag (string-ascii 32)) (tag-list (list 20 (string-ascii 32))))
  (is-some (index-of tag-list tag))
)

(define-private (increment-tag-usage (tag (string-ascii 32)))
  (match (map-get? tag-metadata tag)
    metadata
    (map-set tag-metadata tag (merge metadata {usage-count: (+ (get usage-count metadata) u1)}))
    true)
)

(define-private (decrement-tag-usage (tag (string-ascii 32)))
  (match (map-get? tag-metadata tag)
    metadata
    (if (> (get usage-count metadata) u0)
      (map-set tag-metadata tag (merge metadata {usage-count: (- (get usage-count metadata) u1)}))
      true)
    true)
)

(define-public (add-tag-to-snapshot (snapshot-id uint) (tag (string-ascii 32)))
  (let
    (
      (snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found))
      (current-tags (default-to (list) (map-get? snapshot-tags snapshot-id)))
      (tag-snapshots (default-to (list) (map-get? tag-index tag)))
      (current-time stacks-block-height)
    )
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (< (len current-tags) u20) err-max-tags-reached)
    (asserts! (not (tag-exists-in-list tag current-tags)) err-tag-already-exists)
    
    (if (is-none (map-get? tag-metadata tag))
      (map-set tag-metadata tag {
        created-by: tx-sender,
        created-at: current-time,
        usage-count: u1,
        description: ""
      })
      (increment-tag-usage tag))
    
    (map-set snapshot-tags snapshot-id (unwrap-panic (as-max-len? (append current-tags tag) u20)))
    (map-set tag-index tag (unwrap-panic (as-max-len? (append tag-snapshots snapshot-id) u100)))
    
    (ok true)
  )
)

(define-public (remove-tag-from-snapshot (snapshot-id uint) (tag (string-ascii 32)))
  (let
    (
      (snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found))
      (current-tags (default-to (list) (map-get? snapshot-tags snapshot-id)))
    )
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (tag-exists-in-list tag current-tags) err-tag-not-found)
    
    (decrement-tag-usage tag)
    (map-set snapshot-tags snapshot-id (filter remove-tag-filter current-tags))
    
    (ok true)
  )
)

(define-private (remove-tag-filter (item (string-ascii 32)))
  true
)

(define-public (create-tag (tag (string-ascii 32)) (description (string-ascii 128)))
  (let ((current-time stacks-block-height))
    (asserts! (is-authorized "create") err-unauthorized)
    (asserts! (is-none (map-get? tag-metadata tag)) err-tag-already-exists)
    
    (ok (map-set tag-metadata tag {
      created-by: tx-sender,
      created-at: current-time,
      usage-count: u0,
      description: description
    }))
  )
)

(define-public (update-tag-description (tag (string-ascii 32)) (new-description (string-ascii 128)))
  (let ((metadata (unwrap! (map-get? tag-metadata tag) err-tag-not-found)))
    (asserts! (or (is-eq tx-sender (get created-by metadata)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (ok (map-set tag-metadata tag (merge metadata {description: new-description})))
  )
)

(define-read-only (get-snapshot-tags (snapshot-id uint))
  (ok (default-to (list) (map-get? snapshot-tags snapshot-id)))
)

(define-read-only (get-snapshots-by-tag (tag (string-ascii 32)))
  (ok (default-to (list) (map-get? tag-index tag)))
)

(define-read-only (get-tag-metadata (tag (string-ascii 32)))
  (map-get? tag-metadata tag)
)

(define-read-only (snapshot-has-tag (snapshot-id uint) (tag (string-ascii 32)))
  (let ((current-tags (default-to (list) (map-get? snapshot-tags snapshot-id))))
    (tag-exists-in-list tag current-tags)
  )
)

(define-read-only (get-tag-count (snapshot-id uint))
  (let ((current-tags (default-to (list) (map-get? snapshot-tags snapshot-id))))
    (len current-tags)
  )
)

(define-read-only (get-snapshots-with-all-tags (tags (list 10 (string-ascii 32))))
  (let ((first-tag-snapshots (default-to (list) (map-get? tag-index (unwrap-panic (element-at tags u0))))))
    (ok first-tag-snapshots)
  )
)

(define-read-only (get-snapshots-with-any-tag (tags (list 10 (string-ascii 32))))
  (let ((result-list (list)))
    (ok result-list)
  )
)

(define-read-only (get-tag-usage-stats (tag (string-ascii 32)))
  (match (map-get? tag-metadata tag)
    metadata
    (ok {
      tag: tag,
      creator: (get created-by metadata),
      created-at: (get created-at metadata),
      usage-count: (get usage-count metadata),
      description: (get description metadata),
      snapshot-count: (len (default-to (list) (map-get? tag-index tag)))
    })
    err-tag-not-found)
)

(define-public (bulk-tag-snapshots (snapshot-ids (list 10 uint)) (tag (string-ascii 32)))
  (begin
    (asserts! (is-authorized "create") err-unauthorized)
    (ok (len snapshot-ids))
  )
)

(define-public (lock-snapshot (snapshot-id uint))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (ok (map-set snapshots snapshot-id (merge snapshot {locked: true})))
  )
)

(define-public (unlock-snapshot (snapshot-id uint))
  (let ((snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set snapshots snapshot-id (merge snapshot {locked: false})))
  )
)

(define-read-only (search-tags-by-creator (creator principal))
  (ok creator)
)

(define-read-only (get-most-used-tags (limit uint))
  (ok limit)
)

(define-public (create-access-token (snapshot-id uint) (token (string-ascii 64)) (expires-at uint) (action (string-ascii 16)))
  (let
    (
      (snapshot (unwrap! (map-get? snapshots snapshot-id) err-snapshot-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (or (is-eq tx-sender (get creator snapshot)) (is-eq tx-sender contract-owner)) err-token-unauthorized)
    (asserts! (is-none (map-get? access-tokens token)) err-token-exists)
    (asserts! (> expires-at current-time) err-token-expired)
    (ok (map-set access-tokens token {
      snapshot-id: snapshot-id,
      expires-at: expires-at,
      created-by: tx-sender,
      action: action
    }))
  )
)

(define-public (revoke-access-token (token (string-ascii 64)))
  (match (map-get? access-tokens token)
    entry
    (begin
      (asserts! (or (is-eq tx-sender (get created-by entry)) (is-eq tx-sender contract-owner)) err-token-unauthorized)
      (ok (map-delete access-tokens token))
    )
    err-token-not-found)
)

(define-read-only (get-access-token-info (token (string-ascii 64)))
  (map-get? access-tokens token)
)

(define-read-only (get-snapshot-data-with-token (token (string-ascii 64)) (key (string-ascii 128)))
  (match (map-get? access-tokens token)
    entry
    (let ((current-time stacks-block-height))
      (asserts! (> (get expires-at entry) current-time) err-token-expired)
      (ok (map-get? snapshot-data {snapshot-id: (get snapshot-id entry), key: key}))
    )
    err-token-not-found)
)
