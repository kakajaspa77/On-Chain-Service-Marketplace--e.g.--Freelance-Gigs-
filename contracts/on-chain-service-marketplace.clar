(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_SERVICE_NOT_FOUND (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_SERVICE_NOT_AVAILABLE (err u103))
(define-constant ERR_JOB_NOT_FOUND (err u104))
(define-constant ERR_NOT_SERVICE_PROVIDER (err u105))
(define-constant ERR_NOT_CLIENT (err u106))
(define-constant ERR_INVALID_STATUS (err u107))
(define-constant ERR_ALREADY_EXISTS (err u108))
(define-constant ERR_PAYMENT_FAILED (err u109))
(define-constant ERR_PACKAGE_NOT_FOUND (err u110))
(define-constant ERR_INVALID_TIER (err u111))
(define-constant ERR_METRICS_NOT_FOUND (err u112))
(define-constant ERR_AUTO_FINALIZE_TOO_EARLY (err u113))
(define-constant AUTO_FINALIZE_PERIOD u144) ;; ~24 hours

(define-data-var next-service-id uint u1)
(define-data-var next-job-id uint u1)
(define-data-var platform-fee-rate uint u250)

(define-map services
  { service-id: uint }
  {
    provider: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    price: uint,
    delivery-time: uint,
    is-active: bool,
    rating: uint,
    total-orders: uint
  }
)

(define-map jobs
  { job-id: uint }
  {
    service-id: uint,
    client: principal,
    provider: principal,
    amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    deadline: uint,
    escrow-amount: uint,
    package-tier: uint
  }
)

(define-map service-reviews
  { job-id: uint }
  {
    rating: uint,
    review: (string-ascii 200),
    reviewer: principal
  }
)

(define-map provider-profiles
  { provider: principal }
  {
    name: (string-ascii 50),
    bio: (string-ascii 200),
    skills: (string-ascii 100),
    total-earnings: uint,
    completed-jobs: uint,
    average-rating: uint
  }
)

(define-map balances principal uint)

(define-map provider-metrics
  { provider: principal }
  {
    total-jobs: uint,
    completed-on-time: uint,
    disputed-jobs: uint,
    reliability-score: uint
  }
)

(define-map service-packages
  { service-id: uint, tier: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 300),
    price: uint,
    delivery-time: uint,
    revisions: uint,
    features: (string-ascii 200),
    is-active: bool
  }
)

(define-map completion-timestamps
  { job-id: uint }
  { timestamp: uint }
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-job (job-id uint))
  (map-get? jobs { job-id: job-id })
)

(define-read-only (get-provider-profile (provider principal))
  (map-get? provider-profiles { provider: provider })
)

(define-read-only (get-service-review (job-id uint))
  (map-get? service-reviews { job-id: job-id })
)

(define-read-only (get-balance (user principal))
  (default-to u0 (map-get? balances user))
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (get-service-package (service-id uint) (tier uint))
  (map-get? service-packages { service-id: service-id, tier: tier })
)

(define-read-only (get-provider-metrics (provider principal))
  (map-get? provider-metrics { provider: provider })
)

(define-public (create-provider-profile (name (string-ascii 50)) (bio (string-ascii 200)) (skills (string-ascii 100)))
  (let ((existing-profile (map-get? provider-profiles { provider: tx-sender })))
    (asserts! (is-none existing-profile) ERR_ALREADY_EXISTS)
    (map-set provider-profiles
      { provider: tx-sender }
      {
        name: name,
        bio: bio,
        skills: skills,
        total-earnings: u0,
        completed-jobs: u0,
        average-rating: u0
      }
    )
    (ok (map-set provider-metrics
      { provider: tx-sender }
      {
        total-jobs: u0,
        completed-on-time: u0,
        disputed-jobs: u0,
        reliability-score: u100
      }
    ))
  )
)

(define-public (create-service 
  (title (string-ascii 100)) 
  (description (string-ascii 500)) 
  (category (string-ascii 50)) 
  (price uint) 
  (delivery-time uint))
  (let ((service-id (var-get next-service-id)))
    (asserts! (> price u0) ERR_INVALID_AMOUNT)
    (asserts! (> delivery-time u0) ERR_INVALID_AMOUNT)
    (map-set services
      { service-id: service-id }
      {
        provider: tx-sender,
        title: title,
        description: description,
        category: category,
        price: price,
        delivery-time: delivery-time,
        is-active: true,
        rating: u0,
        total-orders: u0
      }
    )
    (var-set next-service-id (+ service-id u1))
    (ok service-id)
  )
)

(define-public (create-service-package 
  (service-id uint) 
  (tier uint) 
  (name (string-ascii 50)) 
  (description (string-ascii 300)) 
  (price uint) 
  (delivery-time uint) 
  (revisions uint) 
  (features (string-ascii 200)))
  (let ((service (unwrap! (map-get? services { service-id: service-id }) ERR_SERVICE_NOT_FOUND)))
    (asserts! (is-eq (get provider service) tx-sender) ERR_NOT_SERVICE_PROVIDER)
    (asserts! (> price u0) ERR_INVALID_AMOUNT)
    (asserts! (> delivery-time u0) ERR_INVALID_AMOUNT)
    (asserts! (<= tier u3) ERR_INVALID_TIER)
    (asserts! (> tier u0) ERR_INVALID_TIER)
    
    (ok (map-set service-packages
      { service-id: service-id, tier: tier }
      {
        name: name,
        description: description,
        price: price,
        delivery-time: delivery-time,
        revisions: revisions,
        features: features,
        is-active: true
      }
    ))
  )
)

(define-public (update-package-status (service-id uint) (tier uint) (is-active bool))
  (let (
    (service (unwrap! (map-get? services { service-id: service-id }) ERR_SERVICE_NOT_FOUND))
    (package (unwrap! (map-get? service-packages { service-id: service-id, tier: tier }) ERR_PACKAGE_NOT_FOUND))
  )
    (asserts! (is-eq (get provider service) tx-sender) ERR_NOT_SERVICE_PROVIDER)
    (ok (map-set service-packages
      { service-id: service-id, tier: tier }
      (merge package { is-active: is-active })
    ))
  )
)

(define-public (update-service-status (service-id uint) (is-active bool))
  (let ((service (unwrap! (map-get? services { service-id: service-id }) ERR_SERVICE_NOT_FOUND)))
    (asserts! (is-eq (get provider service) tx-sender) ERR_NOT_SERVICE_PROVIDER)
    (ok (map-set services
      { service-id: service-id }
      (merge service { is-active: is-active })
    ))
  )
)

(define-public (hire-service (service-id uint))
  (let (
    (service (unwrap! (map-get? services { service-id: service-id }) ERR_SERVICE_NOT_FOUND))
    (job-id (var-get next-job-id))
    (service-price (get price service))
    (platform-fee (/ (* service-price (var-get platform-fee-rate)) u10000))
    (total-amount (+ service-price platform-fee))
  )
    (asserts! (get is-active service) ERR_SERVICE_NOT_AVAILABLE)
    (asserts! (not (is-eq tx-sender (get provider service))) ERR_UNAUTHORIZED)
    
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    
    (map-set jobs
      { job-id: job-id }
      {
        service-id: service-id,
        client: tx-sender,
        provider: (get provider service),
        amount: service-price,
        status: "in-progress",
        created-at: stacks-block-height,
        deadline: (+ stacks-block-height (get delivery-time service)),
        escrow-amount: total-amount,
        package-tier: u0
      }
    )
    
    (map-set services
      { service-id: service-id }
      (merge service { total-orders: (+ (get total-orders service) u1) })
    )
    
    (var-set next-job-id (+ job-id u1))
    (ok job-id)
  )
)

(define-public (hire-service-package (service-id uint) (tier uint))
  (let (
    (service (unwrap! (map-get? services { service-id: service-id }) ERR_SERVICE_NOT_FOUND))
    (package (unwrap! (map-get? service-packages { service-id: service-id, tier: tier }) ERR_PACKAGE_NOT_FOUND))
    (job-id (var-get next-job-id))
    (package-price (get price package))
    (platform-fee (/ (* package-price (var-get platform-fee-rate)) u10000))
    (total-amount (+ package-price platform-fee))
  )
    (asserts! (get is-active service) ERR_SERVICE_NOT_AVAILABLE)
    (asserts! (get is-active package) ERR_SERVICE_NOT_AVAILABLE)
    (asserts! (not (is-eq tx-sender (get provider service))) ERR_UNAUTHORIZED)
    
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    
    (map-set jobs
      { job-id: job-id }
      {
        service-id: service-id,
        client: tx-sender,
        provider: (get provider service),
        amount: package-price,
        status: "in-progress",
        created-at: stacks-block-height,
        deadline: (+ stacks-block-height (get delivery-time package)),
        escrow-amount: total-amount,
        package-tier: tier
      }
    )
    
    (map-set services
      { service-id: service-id }
      (merge service { total-orders: (+ (get total-orders service) u1) })
    )
    
    (var-set next-job-id (+ job-id u1))
    (ok job-id)
  )
)

(define-private (process-job-finalization (job-id uint) (job {service-id: uint, client: principal, provider: principal, amount: uint, status: (string-ascii 20), created-at: uint, deadline: uint, escrow-amount: uint, package-tier: uint}))
  (let (
    (provider (get provider job))
    (platform-fee (/ (* (get amount job) (var-get platform-fee-rate)) u10000))
    (provider-amount (get amount job))
    (completion-time (default-to stacks-block-height (get timestamp (map-get? completion-timestamps { job-id: job-id }))))
    (is-on-time (<= completion-time (get deadline job)))
  )
    (try! (as-contract (stx-transfer? provider-amount tx-sender provider)))
    (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT_OWNER)))

    (map-set jobs
      { job-id: job-id }
      (merge job { status: "paid", escrow-amount: u0 })
    )

    (let ((current-profile (default-to
      { name: "", bio: "", skills: "", total-earnings: u0, completed-jobs: u0, average-rating: u0 }
      (map-get? provider-profiles { provider: provider }))))
      (map-set provider-profiles
        { provider: provider }
        (merge current-profile {
          total-earnings: (+ (get total-earnings current-profile) provider-amount),
          completed-jobs: (+ (get completed-jobs current-profile) u1)
        })
      )
    )

    (let ((current-metrics (default-to
      { total-jobs: u0, completed-on-time: u0, disputed-jobs: u0, reliability-score: u100 }
      (map-get? provider-metrics { provider: provider }))))
      (let (
        (new-total-jobs (+ (get total-jobs current-metrics) u1))
        (new-on-time (if is-on-time (+ (get completed-on-time current-metrics) u1) (get completed-on-time current-metrics)))
        (on-time-rate (/ (* new-on-time u100) new-total-jobs))
        (dispute-rate (/ (* (get disputed-jobs current-metrics) u100) new-total-jobs))
        (new-score (if (> dispute-rate u20) (- on-time-rate u20) on-time-rate))
      )
        (map-set provider-metrics
          { provider: provider }
          (merge current-metrics {
            total-jobs: new-total-jobs,
            completed-on-time: new-on-time,
            reliability-score: new-score
          })
        )
      )
    )
    (ok true)
  )
)

(define-public (auto-finalize-job (job-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (completion-entry (unwrap! (map-get? completion-timestamps { job-id: job-id }) ERR_METRICS_NOT_FOUND))
    (completion-time (get timestamp completion-entry))
  )
    (asserts! (is-eq (get provider job) tx-sender) ERR_NOT_SERVICE_PROVIDER)
    (asserts! (is-eq (get status job) "completed") ERR_INVALID_STATUS)
    (asserts! (> stacks-block-height (+ completion-time AUTO_FINALIZE_PERIOD)) ERR_AUTO_FINALIZE_TOO_EARLY)
    
    (process-job-finalization job-id job)
  )
)

(define-public (complete-job (job-id uint))
  (let ((job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND)))
    (asserts! (is-eq (get provider job) tx-sender) ERR_NOT_SERVICE_PROVIDER)
    (asserts! (is-eq (get status job) "in-progress") ERR_INVALID_STATUS)
    
    (map-set completion-timestamps
      { job-id: job-id }
      { timestamp: stacks-block-height }
    )
    
    (ok (map-set jobs
      { job-id: job-id }
      (merge job { status: "completed" })
    ))
  )
)

(define-public (approve-completion (job-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
  )
    (asserts! (is-eq (get client job) tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status job) "completed") ERR_INVALID_STATUS)
    (process-job-finalization job-id job)
  )
)

(define-public (dispute-job (job-id uint))
  (let ((job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND)))
    (asserts! (or (is-eq (get client job) tx-sender) (is-eq (get provider job) tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq (get status job) "in-progress") (is-eq (get status job) "completed")) ERR_INVALID_STATUS)

    (map-set jobs
      { job-id: job-id }
      (merge job { status: "disputed" })
    )

    (let ((provider (get provider job)))
      (let ((current-metrics (default-to
        { total-jobs: u0, completed-on-time: u0, disputed-jobs: u0, reliability-score: u100 }
        (map-get? provider-metrics { provider: provider }))))
        (let (
          (new-disputed-count (+ (get disputed-jobs current-metrics) u1))
          (total-jobs-count (get total-jobs current-metrics))
          (dispute-rate (if (> total-jobs-count u0) (/ (* new-disputed-count u100) total-jobs-count) u0))
          (on-time-rate (if (> total-jobs-count u0) (/ (* (get completed-on-time current-metrics) u100) total-jobs-count) u100))
          (new-score (if (> dispute-rate u20) (- on-time-rate u20) on-time-rate))
        )
          (map-set provider-metrics
            { provider: provider }
            (merge current-metrics {
              disputed-jobs: new-disputed-count,
              reliability-score: new-score
            })
          )
        )
      )
    )

    (ok true)
  )
)

(define-public (resolve-dispute (job-id uint) (favor-client bool))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (escrow-amount (get escrow-amount job))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status job) "disputed") ERR_INVALID_STATUS)
    
    (if favor-client
      (try! (as-contract (stx-transfer? escrow-amount tx-sender (get client job))))
      (try! (as-contract (stx-transfer? escrow-amount tx-sender (get provider job))))
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: "resolved", escrow-amount: u0 })
    )
    
    (ok true)
  )
)

(define-public (submit-review (job-id uint) (rating uint) (review (string-ascii 200)))
  (let ((job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND)))
    (asserts! (is-eq (get client job) tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status job) "paid") ERR_INVALID_STATUS)
    (asserts! (<= rating u5) ERR_INVALID_AMOUNT)
    (asserts! (> rating u0) ERR_INVALID_AMOUNT)
    
    (map-set service-reviews
      { job-id: job-id }
      {
        rating: rating,
        review: review,
        reviewer: tx-sender
      }
    )
    
    (let (
      (service-id (get service-id job))
      (service (unwrap! (map-get? services { service-id: service-id }) ERR_SERVICE_NOT_FOUND))
      (current-rating (get rating service))
      (total-orders (get total-orders service))
      (new-rating (if (is-eq current-rating u0)
        rating
        (/ (+ (* current-rating (- total-orders u1)) rating) total-orders)
      ))
    )
      (map-set services
        { service-id: service-id }
        (merge service { rating: new-rating })
      )
    )
    
    (ok true)
  )
)

(define-public (withdraw-earnings)
  (let ((balance (get-balance tx-sender)))
    (asserts! (> balance u0) ERR_INVALID_AMOUNT)
    (map-delete balances tx-sender)
    (try! (as-contract (stx-transfer? balance tx-sender tx-sender)))
    (ok balance)
  )
)

(define-public (recalculate-reliability-score (provider principal))
  (let ((current-metrics (unwrap! (map-get? provider-metrics { provider: provider }) ERR_METRICS_NOT_FOUND)))
    (let (
      (total-jobs (get total-jobs current-metrics))
      (on-time-count (get completed-on-time current-metrics))
      (disputed-count (get disputed-jobs current-metrics))
      (on-time-rate (if (> total-jobs u0) (/ (* on-time-count u100) total-jobs) u100))
      (dispute-rate (if (> total-jobs u0) (/ (* disputed-count u100) total-jobs) u0))
      (penalty (if (> dispute-rate u20) u20 u0))
      (final-score (if (>= on-time-rate penalty) (- on-time-rate penalty) u0))
    )
      (ok (map-set provider-metrics
        { provider: provider }
        (merge current-metrics { reliability-score: final-score })
      ))
    )
  )
)

(define-public (cancel-job (job-id uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (escrow (get escrow-amount job))
  )
    (asserts! (is-eq (get client job) tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status job) "in-progress") ERR_INVALID_STATUS)
    (asserts! (> escrow u0) ERR_INVALID_AMOUNT)
    (try! (as-contract (stx-transfer? escrow tx-sender (get client job))))
    (map-set jobs
      { job-id: job-id }
      (merge job { status: "cancelled", escrow-amount: u0 })
    )
    (ok true)
  )
)

(define-public (tip-provider (job-id uint) (amount uint))
  (let (
    (job (unwrap! (map-get? jobs { job-id: job-id }) ERR_JOB_NOT_FOUND))
    (provider (get provider job))
  )
    (asserts! (is-eq (get client job) tx-sender) ERR_NOT_CLIENT)
    (asserts! (is-eq (get status job) "paid") ERR_INVALID_STATUS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    (try! (stx-transfer? amount tx-sender provider))
    
    (let ((current-profile (default-to
      { name: "", bio: "", skills: "", total-earnings: u0, completed-jobs: u0, average-rating: u0 }
      (map-get? provider-profiles { provider: provider }))))
      (map-set provider-profiles
        { provider: provider }
        (merge current-profile {
          total-earnings: (+ (get total-earnings current-profile) amount)
        })
      )
    )
    (ok true)
  )
)