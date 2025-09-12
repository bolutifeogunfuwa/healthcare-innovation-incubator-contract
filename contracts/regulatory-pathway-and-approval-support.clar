;; Regulatory Pathway and Approval Support Smart Contract
;; Healthcare Innovation Incubator System
;; Manages regulatory compliance tracking and approval processes for healthcare innovations

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_STATUS (err u422))

;; Status constants
(define-constant STATUS_INITIATED u1)
(define-constant STATUS_UNDER_REVIEW u2)
(define-constant STATUS_PENDING_DOCS u3)
(define-constant STATUS_APPROVED u4)
(define-constant STATUS_REJECTED u5)
(define-constant STATUS_SUSPENDED u6)

;; Data Variables
(define-data-var next-application-id uint u1)
(define-data-var total-applications uint u0)
(define-data-var approved-applications uint u0)
(define-data-var rejected-applications uint u0)

;; Data Maps
(define-map regulatory-applications
  uint ;; application-id
  {
    startup-id: uint,
    applicant: principal,
    product-name: (string-ascii 100),
    product-category: (string-ascii 50),
    regulatory-body: (string-ascii 50),
    application-date: uint,
    status: uint,
    reviewer: (optional principal),
    review-date: (optional uint),
    approval-date: (optional uint),
    rejection-reason: (optional (string-ascii 500)),
    compliance-score: uint,
    estimated-approval-time: uint,
    priority-level: uint
  }
)

(define-map compliance-documents
  { application-id: uint, doc-type: (string-ascii 50) }
  {
    document-hash: (buff 32),
    upload-date: uint,
    verified: bool,
    verifier: (optional principal),
    expiry-date: (optional uint),
    document-size: uint,
    compliance-status: uint
  }
)

(define-map regulatory-milestones
  { application-id: uint, milestone-id: uint }
  {
    milestone-name: (string-ascii 100),
    description: (string-ascii 500),
    target-date: uint,
    completion-date: (optional uint),
    status: uint,
    responsible-party: principal,
    completion-proof: (optional (buff 32)),
    milestone-weight: uint
  }
)

(define-map authorized-reviewers
  principal
  {
    name: (string-ascii 100),
    specialization: (string-ascii 100),
    approval-authority: uint,
    active-cases: uint,
    total-reviews: uint,
    approval-rate: uint,
    registration-date: uint
  }
)

(define-map compliance-audits
  uint ;; audit-id
  {
    application-id: uint,
    auditor: principal,
    audit-date: uint,
    findings: (string-ascii 1000),
    compliance-level: uint,
    recommendations: (string-ascii 1000),
    follow-up-required: bool,
    audit-score: uint
  }
)

;; Private Functions
(define-private (is-authorized-reviewer (user principal))
  (is-some (map-get? authorized-reviewers user))
)

(define-private (calculate-compliance-score (application-id uint))
  (let (
    (base-score u75)
    (doc-count (get-document-count application-id))
    (milestone-completion (get-milestone-completion-rate application-id))
  )
    (+ base-score 
       (* doc-count u5)
       (/ (* milestone-completion u20) u100)
    )
  )
)

(define-private (get-document-count (application-id uint))
  ;; Simplified document counting logic
  u10
)

(define-private (get-milestone-completion-rate (application-id uint))
  ;; Simplified milestone completion calculation
  u80
)

(define-private (validate-status-transition (current-status uint) (new-status uint))
  (or
    (and (is-eq current-status STATUS_INITIATED) (is-eq new-status STATUS_UNDER_REVIEW))
    (and (is-eq current-status STATUS_UNDER_REVIEW) (is-eq new-status STATUS_PENDING_DOCS))
    (and (is-eq current-status STATUS_UNDER_REVIEW) (is-eq new-status STATUS_APPROVED))
    (and (is-eq current-status STATUS_UNDER_REVIEW) (is-eq new-status STATUS_REJECTED))
    (and (is-eq current-status STATUS_PENDING_DOCS) (is-eq new-status STATUS_UNDER_REVIEW))
    (and (is-eq current-status STATUS_APPROVED) (is-eq new-status STATUS_SUSPENDED))
  )
)

;; Public Functions
(define-public (submit-regulatory-application
  (startup-id uint)
  (product-name (string-ascii 100))
  (product-category (string-ascii 50))
  (regulatory-body (string-ascii 50))
  (priority-level uint)
)
  (let (
    (application-id (var-get next-application-id))
  )
    (asserts! (> (len product-name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len product-category) u0) ERR_INVALID_INPUT)
    (asserts! (and (>= priority-level u1) (<= priority-level u5)) ERR_INVALID_INPUT)
    
    (map-set regulatory-applications
      application-id
      {
        startup-id: startup-id,
        applicant: tx-sender,
        product-name: product-name,
        product-category: product-category,
        regulatory-body: regulatory-body,
        application-date: block-height,
        status: STATUS_INITIATED,
        reviewer: none,
        review-date: none,
        approval-date: none,
        rejection-reason: none,
        compliance-score: u0,
        estimated-approval-time: u0,
        priority-level: priority-level
      }
    )
    
    (var-set next-application-id (+ application-id u1))
    (var-set total-applications (+ (var-get total-applications) u1))
    
    (ok application-id)
  )
)

(define-public (assign-reviewer (application-id uint) (reviewer principal))
  (let (
    (application (unwrap! (map-get? regulatory-applications application-id) ERR_NOT_FOUND))
  )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-authorized-reviewer tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (is-authorized-reviewer reviewer) ERR_INVALID_INPUT)
    (asserts! (is-eq (get status application) STATUS_INITIATED) ERR_INVALID_STATUS)
    
    (map-set regulatory-applications
      application-id
      (merge application {
        reviewer: (some reviewer),
        review-date: (some block-height),
        status: STATUS_UNDER_REVIEW
      })
    )
    
    (ok true)
  )
)

(define-public (update-application-status
  (application-id uint)
  (new-status uint)
  (notes (optional (string-ascii 500)))
)
  (let (
    (application (unwrap! (map-get? regulatory-applications application-id) ERR_NOT_FOUND))
    (current-status (get status application))
  )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER)
                  (is-eq tx-sender (unwrap! (get reviewer application) ERR_NOT_AUTHORIZED)))
              ERR_NOT_AUTHORIZED)
    (asserts! (validate-status-transition current-status new-status) ERR_INVALID_STATUS)
    
    (let (
      (updated-application
        (merge application {
          status: new-status,
          approval-date: (if (is-eq new-status STATUS_APPROVED) (some block-height) none),
          rejection-reason: (if (is-eq new-status STATUS_REJECTED) notes none)
        })
      )
    )
      (map-set regulatory-applications application-id updated-application)
      
      ;; Update counters
      (if (is-eq new-status STATUS_APPROVED)
        (var-set approved-applications (+ (var-get approved-applications) u1))
        (if (is-eq new-status STATUS_REJECTED)
          (var-set rejected-applications (+ (var-get rejected-applications) u1))
          true
        )
      )
      
      (ok true)
    )
  )
)

(define-public (upload-compliance-document
  (application-id uint)
  (doc-type (string-ascii 50))
  (document-hash (buff 32))
  (document-size uint)
  (expiry-date (optional uint))
)
  (let (
    (application (unwrap! (map-get? regulatory-applications application-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get applicant application)) ERR_NOT_AUTHORIZED)
    (asserts! (> (len doc-type) u0) ERR_INVALID_INPUT)
    (asserts! (> document-size u0) ERR_INVALID_INPUT)
    
    (map-set compliance-documents
      { application-id: application-id, doc-type: doc-type }
      {
        document-hash: document-hash,
        upload-date: block-height,
        verified: false,
        verifier: none,
        expiry-date: expiry-date,
        document-size: document-size,
        compliance-status: u1
      }
    )
    
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-application-details (application-id uint))
  (map-get? regulatory-applications application-id)
)

(define-read-only (get-application-status (application-id uint))
  (match (map-get? regulatory-applications application-id)
    application (ok (get status application))
    ERR_NOT_FOUND
  )
)

(define-read-only (get-compliance-document (application-id uint) (doc-type (string-ascii 50)))
  (map-get? compliance-documents { application-id: application-id, doc-type: doc-type })
)

(define-read-only (get-system-statistics)
  {
    total-applications: (var-get total-applications),
    approved-applications: (var-get approved-applications),
    rejected-applications: (var-get rejected-applications),
    pending-applications: (- (var-get total-applications) (+ (var-get approved-applications) (var-get rejected-applications))),
    approval-rate: (if (> (var-get total-applications) u0)
                     (/ (* (var-get approved-applications) u100) (var-get total-applications))
                     u0)
  }
)

(define-read-only (is-contract-owner (user principal))
  (is-eq user CONTRACT_OWNER)
)


;; title: regulatory-pathway-and-approval-support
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

