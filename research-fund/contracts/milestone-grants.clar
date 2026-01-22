;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-milestone-incomplete (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-already-approved (err u107))

;; Grant Status Types
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-rejected u4)

;; Milestone Status
(define-constant milestone-pending u0)
(define-constant milestone-submitted u1)
(define-constant milestone-approved u2)
(define-constant milestone-rejected u3)

;; Data Variables
(define-data-var next-grant-id uint u1)
(define-data-var total-grants-pool uint u0)
(define-data-var total-disbursed uint u0)

;; Reviewers Map
(define-map reviewers principal bool)

;; Grant Applications
(define-map grants
  uint
  {
    researcher: principal,
    title: (string-ascii 200),
    description: (string-utf8 1000),
    total-amount: uint,
    disbursed-amount: uint,
    status: uint,
    institution: (string-ascii 100),
    research-field: (string-ascii 50),
    created-at: uint,
    approved-by: (optional principal)
  }
)

;; Milestones for each grant
(define-map milestones
  { grant-id: uint, milestone-id: uint }
  {
    description: (string-utf8 500),
    amount: uint,
    deadline: uint,
    status: uint,
    submission-hash: (optional (buff 32)),
    reviewed-by: (optional principal),
    completed-at: (optional uint)
  }
)

;; Grant milestone count
(define-map grant-milestone-count uint uint)

;; Researcher statistics
(define-map researcher-stats
  principal
  {
    total-grants: uint,
    active-grants: uint,
    completed-grants: uint,
    total-received: uint
  }
)

;; Admin Functions
(define-public (add-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set reviewers reviewer true)
    (ok true)))

(define-public (remove-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete reviewers reviewer)
    (ok true)))

(define-public (fund-grants-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set total-grants-pool (+ (var-get total-grants-pool) amount))
    (ok true)))

;; Grant Application Functions
(define-public (submit-grant-application
    (title (string-ascii 200))
    (description (string-utf8 1000))
    (total-amount uint)
    (institution (string-ascii 100))
    (research-field (string-ascii 50)))
  (let
    ((grant-id (var-get next-grant-id))
     (researcher-data (default-to 
       { total-grants: u0, active-grants: u0, completed-grants: u0, total-received: u0 }
       (map-get? researcher-stats tx-sender))))
    (asserts! (> total-amount u0) err-invalid-amount)
    (map-set grants grant-id {
      researcher: tx-sender,
      title: title,
      description: description,
      total-amount: total-amount,
      disbursed-amount: u0,
      status: status-pending,
      institution: institution,
      research-field: research-field,
      created-at: stacks-block-height,
      approved-by: none
    })
    (map-set researcher-stats tx-sender (merge researcher-data {
      total-grants: (+ (get total-grants researcher-data) u1)
    }))
    (var-set next-grant-id (+ grant-id u1))
    (ok grant-id)))

(define-public (add-milestone
    (grant-id uint)
    (description (string-utf8 500))
    (amount uint)
    (deadline uint))
  (let
    ((grant (unwrap! (map-get? grants grant-id) err-not-found))
     (milestone-count (default-to u0 (map-get? grant-milestone-count grant-id)))
     (current-total (calculate-total-milestones grant-id milestone-count)))
    (asserts! (is-eq (get researcher grant) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status grant) status-pending) err-invalid-status)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= (+ current-total amount) (get total-amount grant)) err-invalid-amount)
    (map-set milestones { grant-id: grant-id, milestone-id: milestone-count } {
      description: description,
      amount: amount,
      deadline: deadline,
      status: milestone-pending,
      submission-hash: none,
      reviewed-by: none,
      completed-at: none
    })
    (map-set grant-milestone-count grant-id (+ milestone-count u1))
    (ok milestone-count)))

(define-public (approve-grant (grant-id uint))
  (let
    ((grant (unwrap! (map-get? grants grant-id) err-not-found))
     (is-reviewer (default-to false (map-get? reviewers tx-sender)))
     (researcher-data (unwrap! (map-get? researcher-stats (get researcher grant)) err-not-found)))
    (asserts! is-reviewer err-unauthorized)
    (asserts! (is-eq (get status grant) status-pending) err-already-approved)
    (asserts! (<= (get total-amount grant) (var-get total-grants-pool)) err-insufficient-funds)
    (map-set grants grant-id (merge grant {
      status: status-approved,
      approved-by: (some tx-sender)
    }))
    (map-set researcher-stats (get researcher grant) (merge researcher-data {
      active-grants: (+ (get active-grants researcher-data) u1)
    }))
    (ok true)))

(define-public (reject-grant (grant-id uint))
  (let
    ((grant (unwrap! (map-get? grants grant-id) err-not-found))
     (is-reviewer (default-to false (map-get? reviewers tx-sender))))
    (asserts! is-reviewer err-unauthorized)
    (asserts! (is-eq (get status grant) status-pending) err-invalid-status)
    (map-set grants grant-id (merge grant { status: status-rejected }))
    (ok true)))

(define-public (submit-milestone-proof (grant-id uint) (milestone-id uint) (proof-hash (buff 32)))
  (let
    ((grant (unwrap! (map-get? grants grant-id) err-not-found))
     (milestone (unwrap! (map-get? milestones { grant-id: grant-id, milestone-id: milestone-id }) err-not-found)))
    (asserts! (is-eq (get researcher grant) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-pending) err-invalid-status)
    (map-set milestones { grant-id: grant-id, milestone-id: milestone-id } (merge milestone {
      status: milestone-submitted,
      submission-hash: (some proof-hash)
    }))
    (ok true)))

(define-public (approve-milestone (grant-id uint) (milestone-id uint))
  (let
    (
      (grant (unwrap! (map-get? grants grant-id) err-not-found))
      (milestone (unwrap! (map-get? milestones { grant-id: grant-id, milestone-id: milestone-id }) err-not-found))
      (is-reviewer (default-to false (map-get? reviewers tx-sender)))
      (milestone-amount (get amount milestone))
      (researcher (get researcher grant))
      (researcher-data (unwrap! (map-get? researcher-stats researcher) err-not-found))
    )
    (asserts! is-reviewer err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-submitted) err-invalid-status)
    (asserts! (<= milestone-amount (var-get total-grants-pool)) err-insufficient-funds)
    
    ;; Update milestone
    (map-set milestones { grant-id: grant-id, milestone-id: milestone-id } (merge milestone {
      status: milestone-approved,
      reviewed-by: (some tx-sender),
      completed-at: (some stacks-block-height)
    }))
    
    ;; Update grant
    (map-set grants grant-id (merge grant {
      disbursed-amount: (+ (get disbursed-amount grant) milestone-amount),
      status: (if (is-eq (+ (get disbursed-amount grant) milestone-amount) (get total-amount grant))
                status-completed
                status-active)
    }))
    
    ;; Update pools
    (var-set total-grants-pool (- (var-get total-grants-pool) milestone-amount))
    (var-set total-disbursed (+ (var-get total-disbursed) milestone-amount))
    
    ;; Update researcher stats
    (map-set researcher-stats researcher (merge researcher-data {
      total-received: (+ (get total-received researcher-data) milestone-amount),
      active-grants: (if (is-eq (+ (get disbursed-amount grant) milestone-amount) (get total-amount grant))
                       (- (get active-grants researcher-data) u1)
                       (get active-grants researcher-data)),
      completed-grants: (if (is-eq (+ (get disbursed-amount grant) milestone-amount) (get total-amount grant))
                          (+ (get completed-grants researcher-data) u1)
                          (get completed-grants researcher-data))
    }))
    
    (ok milestone-amount)))

;; Helper Functions
(define-private (calculate-total-milestones (grant-id uint) (count uint))
  (get total (fold sum-milestone-amount 
    (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20 u21 u22 u23 u24 u25 u26 u27 u28 u29)
    { grant-id: grant-id, total: u0, max-id: count })))

(define-private (sum-milestone-amount (milestone-id uint) (acc { grant-id: uint, total: uint, max-id: uint }))
  (if (< milestone-id (get max-id acc))
    (match (map-get? milestones { grant-id: (get grant-id acc), milestone-id: milestone-id })
      milestone (merge acc { total: (+ (get total acc) (get amount milestone)) })
      acc)
    acc))

;; Read-Only Functions
(define-read-only (get-grant (grant-id uint))
  (ok (map-get? grants grant-id)))

(define-read-only (get-milestone (grant-id uint) (milestone-id uint))
  (ok (map-get? milestones { grant-id: grant-id, milestone-id: milestone-id })))

(define-read-only (get-researcher-stats (researcher principal))
  (ok (map-get? researcher-stats researcher)))

(define-read-only (get-platform-stats)
  (ok {
    total-pool: (var-get total-grants-pool),
    total-disbursed: (var-get total-disbursed),
    total-grants: (- (var-get next-grant-id) u1)
  }))

(define-read-only (is-reviewer (address principal))
  (ok (default-to false (map-get? reviewers address))))

(define-read-only (get-grant-progress (grant-id uint))
  (match (map-get? grants grant-id)
    grant
      (ok (some {
        total-amount: (get total-amount grant),
        disbursed: (get disbursed-amount grant),
        remaining: (- (get total-amount grant) (get disbursed-amount grant)),
        percentage: (/ (* (get disbursed-amount grant) u100) (get total-amount grant)),
        status: (get status grant)
      }))
    (ok none)))

(define-read-only (get-milestone-count (grant-id uint))
  (ok (default-to u0 (map-get? grant-milestone-count grant-id))))