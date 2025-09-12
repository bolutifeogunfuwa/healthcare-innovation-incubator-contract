;; title: regulatory-pathway-and-approval-support
;; version: 1.0.0
;; summary: Healthcare Innovation Incubator - Regulatory Pathway and Approval Support Contract
;; description: This contract manages regulatory compliance tracking, approval workflows,
;;              and milestone verification for healthcare startups.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_ALREADY_EXISTS (err u302))
(define-constant ERR_INVALID_STATUS (err u303))
(define-constant ERR_INVALID_MILESTONE (err u304))
(define-constant ERR_EXPIRED (err u305))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u306))

;; Regulatory body types
(define-constant REGULATORY_FDA u0)
(define-constant REGULATORY_EMA u1)
(define-constant REGULATORY_HEALTH_CANADA u2)
(define-constant REGULATORY_TGA u3)
(define-constant REGULATORY_OTHER u4)

;; Application status codes
(define-constant STATUS_DRAFT u0)
(define-constant STATUS_SUBMITTED u1)
(define-constant STATUS_UNDER_REVIEW u2)
(define-constant STATUS_APPROVED u3)
(define-constant STATUS_REJECTED u4)
(define-constant STATUS_WITHDRAWN u5)

;; Product types
(define-constant PRODUCT_MEDICAL_DEVICE u0)
(define-constant PRODUCT_PHARMACEUTICAL u1)
(define-constant PRODUCT_DIGITAL_HEALTH u2)
(define-constant PRODUCT_DIAGNOSTIC u3)
(define-constant PRODUCT_BIOTECHNOLOGY u4)

;; Data Variables
(define-data-var next-application-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var total-startups uint u0)
(define-data-var approval-fee-base uint u1000) ;; Base fee in STX

;; Data Maps
;; Startup registry for regulatory tracking
(define-map startups
  { startup-id: (string-ascii 64) }
  {
    company-name: (string-utf8 128),
    founder-principal: principal,
    product-type: uint,
    registration-date: uint,
    regulatory-status: uint,
    compliance-score: uint,
    active-applications: uint,
    total-applications: uint,
    last-interaction: uint
  }
)

;; Regulatory applications tracking
(define-map regulatory-applications
  { application-id: uint }
  {
    startup-id: (string-ascii 64),
    regulatory-body: uint,
    application-type: (string-ascii 32),
    product-name: (string-utf8 128),
    submission-date: uint,
    target-approval-date: uint,
    current-status: uint,
    priority-level: uint,
    estimated-cost: uint,
    actual-cost: uint,
    reviewer-notes: (optional (string-utf8 512))
  }
)

;; Milestone tracking system
(define-map regulatory-milestones
  { milestone-id: uint }
  {
    application-id: uint,
    milestone-type: (string-ascii 32),
    description: (string-utf8 256),
    target-date: uint,
    completion-date: (optional uint),
    status: uint,
    completion-evidence: (optional (buff 32)),
    reviewer: (optional principal),
    notes: (optional (string-utf8 256))
  }
)

;; Compliance requirements tracking
(define-map compliance-requirements
  { startup-id: (string-ascii 64), requirement-type: (string-ascii 32) }
  {
    requirement-name: (string-utf8 128),
    regulatory-body: uint,
    mandatory: bool,
    due-date: uint,
    completion-status: uint,
    compliance-evidence: (optional (buff 32)),
    assessor: (optional principal),
    assessment-date: (optional uint)
  }
)

;; Regulatory consultants and advisors
(define-map regulatory-advisors
  { advisor: principal }
  {
    name: (string-utf8 64),
    specialization: (string-ascii 32),
    regulatory-bodies: (list 5 uint),
    approval-authority: uint,
    active-cases: uint,
    success-rate: uint,
    certification-date: uint,
    is-active: bool
  }
)

;; FDA pathway classifications
(define-map fda-pathways
  { startup-id: (string-ascii 64) }
  {
    pathway-type: (string-ascii 32), ;; 510k, PMA, De Novo, etc.
    device-class: uint,
    predicate-device: (optional (string-utf8 128)),
    clinical-trial-required: bool,
    pathway-timeline: uint,
    estimated-cost: uint,
    complexity-score: uint
  }
)

;; Clinical trial management
(define-map clinical-trials
  { trial-id: uint }
  {
    startup-id: (string-ascii 64),
    trial-phase: uint,
    protocol-number: (string-ascii 32),
    start-date: uint,
    estimated-completion: uint,
    participant-count: uint,
    primary-endpoint: (string-utf8 256),
    trial-status: uint,
    sponsor: (optional principal)
  }
)

;; Private Functions

;; Verify regulatory advisor permissions
(define-private (verify-advisor-permissions (advisor principal) (required-authority uint))
  (let ((advisor-info (map-get? regulatory-advisors { advisor: advisor })))
    (match advisor-info
      info (and 
             (get is-active info)
             (>= (get approval-authority info) required-authority))
      false
    )
  )
)

;; Calculate compliance score based on requirements
(define-private (calculate-compliance-score (startup-id (string-ascii 64)))
  ;; Simplified scoring algorithm - in production would be more complex
  (let ((startup-info (map-get? startups { startup-id: startup-id })))
    (match startup-info
      info (get compliance-score info)
      u0
    )
  )
)

;; Validate application status transition
(define-private (is-valid-status-transition (current-status uint) (new-status uint))
  (or
    ;; From DRAFT
    (and (is-eq current-status STATUS_DRAFT)
         (or (is-eq new-status STATUS_SUBMITTED) (is-eq new-status STATUS_WITHDRAWN)))
    ;; From SUBMITTED
    (and (is-eq current-status STATUS_SUBMITTED)
         (or (is-eq new-status STATUS_UNDER_REVIEW) (is-eq new-status STATUS_WITHDRAWN)))
    ;; From UNDER_REVIEW
    (and (is-eq current-status STATUS_UNDER_REVIEW)
         (or (is-eq new-status STATUS_APPROVED) (is-eq new-status STATUS_REJECTED)))
    ;; Emergency withdrawal
    (is-eq new-status STATUS_WITHDRAWN)
  )
)

;; Calculate estimated approval timeline
(define-private (estimate-approval-timeline (product-type uint) (regulatory-body uint))
  (if (is-eq product-type PRODUCT_MEDICAL_DEVICE)
    (if (is-eq regulatory-body REGULATORY_FDA) u180 u150) ;; ~6 months FDA, 5 months others
    (if (is-eq product-type PRODUCT_PHARMACEUTICAL)
      (if (is-eq regulatory-body REGULATORY_FDA) u365 u300) ;; 1 year FDA, 10 months others
      (if (is-eq product-type PRODUCT_DIGITAL_HEALTH)
        u90 ;; 3 months
        (if (is-eq product-type PRODUCT_DIAGNOSTIC)
          u120 ;; 4 months
          u150 ;; Default 5 months
        )
      )
    )
  )
)

;; Generate application hash for tracking
(define-private (generate-application-hash (startup-id (string-ascii 64)) (product-name (string-utf8 128)) (submission-date uint))
  (keccak256 (concat
    (unwrap-panic (to-consensus-buff? startup-id))
    (concat
      (unwrap-panic (to-consensus-buff? product-name))
      (unwrap-panic (to-consensus-buff? submission-date))
    )
  ))
)

;; Public Functions

;; Register a new healthcare startup for regulatory tracking
(define-public (register-startup
    (startup-id (string-ascii 64))
    (company-name (string-utf8 128))
    (founder-principal principal)
    (product-type uint)
  )
  (begin
    (asserts! (is-none (map-get? startups { startup-id: startup-id })) ERR_ALREADY_EXISTS)
    (asserts! (<= product-type PRODUCT_BIOTECHNOLOGY) ERR_INVALID_STATUS)
    
    (map-set startups
      { startup-id: startup-id }
      {
        company-name: company-name,
        founder-principal: founder-principal,
        product-type: product-type,
        registration-date: block-height,
        regulatory-status: STATUS_DRAFT,
        compliance-score: u0,
        active-applications: u0,
        total-applications: u0,
        last-interaction: block-height
      }
    )
    
    (var-set total-startups (+ (var-get total-startups) u1))
    (ok true)
  )
)

;; Submit regulatory application
(define-public (submit-regulatory-application
    (startup-id (string-ascii 64))
    (regulatory-body uint)
    (application-type (string-ascii 32))
    (product-name (string-utf8 128))
    (priority-level uint)
    (estimated-cost uint)
  )
  (let (
    (startup-info (unwrap! (map-get? startups { startup-id: startup-id }) ERR_NOT_FOUND))
    (application-id (var-get next-application-id))
    (timeline (estimate-approval-timeline (get product-type startup-info) regulatory-body))
  )
    (asserts! (verify-advisor-permissions tx-sender u1) ERR_INSUFFICIENT_PERMISSIONS)
    (asserts! (<= regulatory-body REGULATORY_OTHER) ERR_INVALID_STATUS)
    
    ;; Create application record
    (map-set regulatory-applications
      { application-id: application-id }
      {
        startup-id: startup-id,
        regulatory-body: regulatory-body,
        application-type: application-type,
        product-name: product-name,
        submission-date: block-height,
        target-approval-date: (+ block-height timeline),
        current-status: STATUS_SUBMITTED,
        priority-level: priority-level,
        estimated-cost: estimated-cost,
        actual-cost: u0,
        reviewer-notes: none
      }
    )
    
    ;; Update startup statistics
    (map-set startups
      { startup-id: startup-id }
      (merge startup-info {
        active-applications: (+ (get active-applications startup-info) u1),
        total-applications: (+ (get total-applications startup-info) u1),
        regulatory-status: STATUS_SUBMITTED,
        last-interaction: block-height
      })
    )
    
    (var-set next-application-id (+ application-id u1))
    (ok application-id)
  )
)

;; Update application status
(define-public (update-application-status
    (application-id uint)
    (new-status uint)
    (reviewer-notes (optional (string-utf8 512)))
  )
  (let ((application-info (unwrap! (map-get? regulatory-applications { application-id: application-id }) ERR_NOT_FOUND)))
    (asserts! (verify-advisor-permissions tx-sender u2) ERR_INSUFFICIENT_PERMISSIONS)
    (asserts! (is-valid-status-transition (get current-status application-info) new-status) ERR_INVALID_STATUS)
    
    (map-set regulatory-applications
      { application-id: application-id }
      (merge application-info {
        current-status: new-status,
        reviewer-notes: reviewer-notes
      })
    )
    (ok true)
  )
)

;; Track regulatory milestone
(define-public (track-milestone
    (application-id uint)
    (milestone-type (string-ascii 32))
    (description (string-utf8 256))
    (target-date uint)
  )
  (let (
    (application-info (unwrap! (map-get? regulatory-applications { application-id: application-id }) ERR_NOT_FOUND))
    (milestone-id (var-get next-milestone-id))
  )
    (asserts! (verify-advisor-permissions tx-sender u1) ERR_INSUFFICIENT_PERMISSIONS)
    
    (map-set regulatory-milestones
      { milestone-id: milestone-id }
      {
        application-id: application-id,
        milestone-type: milestone-type,
        description: description,
        target-date: target-date,
        completion-date: none,
        status: STATUS_DRAFT,
        completion-evidence: none,
        reviewer: none,
        notes: none
      }
    )
    
    (var-set next-milestone-id (+ milestone-id u1))
    (ok milestone-id)
  )
)

;; Complete milestone
(define-public (complete-milestone
    (milestone-id uint)
    (completion-evidence (optional (buff 32)))
    (notes (optional (string-utf8 256)))
  )
  (let ((milestone-info (unwrap! (map-get? regulatory-milestones { milestone-id: milestone-id }) ERR_NOT_FOUND)))
    (asserts! (verify-advisor-permissions tx-sender u1) ERR_INSUFFICIENT_PERMISSIONS)
    
    (map-set regulatory-milestones
      { milestone-id: milestone-id }
      (merge milestone-info {
        completion-date: (some block-height),
        status: STATUS_APPROVED,
        completion-evidence: completion-evidence,
        reviewer: (some tx-sender),
        notes: notes
      })
    )
    (ok true)
  )
)

;; Set FDA pathway classification
(define-public (set-fda-pathway
    (startup-id (string-ascii 64))
    (pathway-type (string-ascii 32))
    (device-class uint)
    (predicate-device (optional (string-utf8 128)))
    (clinical-trial-required bool)
  )
  (let (
    (startup-info (unwrap! (map-get? startups { startup-id: startup-id }) ERR_NOT_FOUND))
    (timeline (if clinical-trial-required u730 u180)) ;; 2 years vs 6 months
    (cost-estimate (if clinical-trial-required u500000 u50000))
  )
    (asserts! (verify-advisor-permissions tx-sender u3) ERR_INSUFFICIENT_PERMISSIONS)
    
    (map-set fda-pathways
      { startup-id: startup-id }
      {
        pathway-type: pathway-type,
        device-class: device-class,
        predicate-device: predicate-device,
        clinical-trial-required: clinical-trial-required,
        pathway-timeline: timeline,
        estimated-cost: cost-estimate,
        complexity-score: (if clinical-trial-required u8 u4)
      }
    )
    (ok true)
  )
)

;; Authorize regulatory advisor
(define-public (authorize-regulatory-advisor
    (advisor principal)
    (name (string-utf8 64))
    (specialization (string-ascii 32))
    (regulatory-bodies (list 5 uint))
    (approval-authority uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set regulatory-advisors
      { advisor: advisor }
      {
        name: name,
        specialization: specialization,
        regulatory-bodies: regulatory-bodies,
        approval-authority: approval-authority,
        active-cases: u0,
        success-rate: u100,
        certification-date: block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get startup regulatory information
(define-read-only (get-startup-regulatory-status (startup-id (string-ascii 64)))
  (map-get? startups { startup-id: startup-id })
)

;; Get application details
(define-read-only (get-application-details (application-id uint))
  (map-get? regulatory-applications { application-id: application-id })
)

;; Get milestone information
(define-read-only (get-milestone-info (milestone-id uint))
  (map-get? regulatory-milestones { milestone-id: milestone-id })
)

;; Get FDA pathway information
(define-read-only (get-fda-pathway (startup-id (string-ascii 64)))
  (map-get? fda-pathways { startup-id: startup-id })
)

;; Check compliance status
(define-read-only (check-compliance-status (startup-id (string-ascii 64)) (requirement-type (string-ascii 32)))
  (map-get? compliance-requirements { startup-id: startup-id, requirement-type: requirement-type })
)

;; Get advisor information
(define-read-only (get-advisor-info (advisor principal))
  (map-get? regulatory-advisors { advisor: advisor })
)

;; Get approval timeline estimate
(define-read-only (get-approval-timeline-estimate (product-type uint) (regulatory-body uint))
  (ok (estimate-approval-timeline product-type regulatory-body))
)

;; Get total registered startups
(define-read-only (get-total-startups)
  (var-get total-startups)
)

;; Generate compliance report
(define-read-only (generate-compliance-report (startup-id (string-ascii 64)))
  (let ((startup-info (map-get? startups { startup-id: startup-id })))
    (match startup-info
      info {
        startup-exists: true,
        compliance-score: (get compliance-score info),
        regulatory-status: (get regulatory-status info),
        active-applications: (get active-applications info),
        total-applications: (get total-applications info),
        last-interaction: (get last-interaction info)
      }
      { startup-exists: false, compliance-score: u0, regulatory-status: u0, active-applications: u0, total-applications: u0, last-interaction: u0 }
    )
  )
)
