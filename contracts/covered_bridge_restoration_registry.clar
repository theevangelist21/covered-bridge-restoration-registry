;; title: covered_bridge_restoration_registry
;; version: 1.0.0
;; summary: Smart contract for Covered Bridge Restoration Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var next-bridge-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map bridges
  { bridge-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    year-built: uint,
    status: (string-ascii 20),
    restoration-cost: uint,
    completion-percentage: uint,
    owner: principal,
    created-at: uint
  }
)

(define-map restoration-milestones
  { bridge-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    target-date: uint,
    completed: bool,
    completion-date: uint
  }
)

(define-map bridge-funding
  { bridge-id: uint }
  {
    total-pledged: uint,
    funds-received: uint,
    contributor-count: uint
  }
)

(define-public (register-bridge (name (string-ascii 100)) (location (string-ascii 150)) (year-built uint) (restoration-cost uint))
  (let ((bridge-id (var-get next-bridge-id)))
    (if (> (len name) u0)
      (begin
        (map-set bridges
          { bridge-id: bridge-id }
          {
            name: name,
            location: location,
            year-built: year-built,
            status: "registered",
            restoration-cost: restoration-cost,
            completion-percentage: u0,
            owner: tx-sender,
            created-at: burn-block-height
          }
        )
        (map-set bridge-funding
          { bridge-id: bridge-id }
          {
            total-pledged: u0,
            funds-received: u0,
            contributor-count: u0
          }
        )
        (var-set next-bridge-id (+ bridge-id u1))
        (ok bridge-id)
      )
      (err ERR-INVALID-STATUS)
    )
  )
)

(define-public (add-milestone (bridge-id uint) (description (string-ascii 200)) (target-date uint))
  (let ((bridge (map-get? bridges { bridge-id: bridge-id })))
    (if (is-some bridge)
      (let ((milestone-id (+ bridge-id u1)))
        (map-set restoration-milestones
          { bridge-id: bridge-id, milestone-id: milestone-id }
          {
            description: description,
            target-date: target-date,
            completed: false,
            completion-date: u0
          }
        )
        (ok milestone-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-bridge-status (bridge-id uint) (new-status (string-ascii 20)) (completion-percentage uint))
  (let ((bridge (map-get? bridges { bridge-id: bridge-id })))
    (if (is-some bridge)
      (if (is-eq (get owner (unwrap! bridge (err ERR-NOT-FOUND))) tx-sender)
        (begin
          (map-set bridges
            { bridge-id: bridge-id }
            (merge (unwrap! bridge (err ERR-NOT-FOUND)) { status: new-status, completion-percentage: completion-percentage })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (pledge-funds (bridge-id uint) (amount uint))
  (let ((funding (map-get? bridge-funding { bridge-id: bridge-id })))
    (if (is-some funding)
      (begin
        (map-set bridge-funding
          { bridge-id: bridge-id }
          (merge (unwrap! funding (err ERR-NOT-FOUND)) {
            total-pledged: (+ (get total-pledged (unwrap! funding (err ERR-NOT-FOUND))) amount),
            contributor-count: (+ (get contributor-count (unwrap! funding (err ERR-NOT-FOUND))) u1)
          })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-bridge (bridge-id uint))
  (map-get? bridges { bridge-id: bridge-id })
)

(define-read-only (get-bridge-funding (bridge-id uint))
  (map-get? bridge-funding { bridge-id: bridge-id })
)

(define-read-only (get-milestone (bridge-id uint) (milestone-id uint))
  (map-get? restoration-milestones { bridge-id: bridge-id, milestone-id: milestone-id })
)
