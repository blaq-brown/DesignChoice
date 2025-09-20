
;; title: DesignChoice
;; version: 1.0.0
;; summary: A community-driven selection system for visual arts and creative project awards
;; description: This contract enables community voting on creative projects,
;;              with reputation-based voting weights and award distribution

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-insufficient-reputation (err u107))

;; data vars
(define-data-var next-project-id uint u1)
(define-data-var next-award-id uint u1)
(define-data-var min-reputation-to-vote uint u10)
(define-data-var voting-period uint u144) ;; blocks (~24 hours)

;; data maps
;; Projects submitted for community voting
(define-map projects
  { project-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    submission-block: uint,
    vote-count: uint,
    total-vote-weight: uint,
    status: (string-ascii 20) ;; "active", "closed", "awarded"
  }
)

;; User reputation system
(define-map user-reputation
  { user: principal }
  { reputation: uint }
)

;; Voting records
(define-map votes
  { project-id: uint, voter: principal }
  { vote-weight: uint, block-height: uint }
)

;; Awards/prizes
(define-map awards
  { award-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    prize-amount: uint,
    sponsor: principal,
    active: bool
  }
)

;; Project awards tracking
(define-map project-awards
  { project-id: uint, award-id: uint }
  { awarded: bool, award-block: uint }
)

;; public functions

;; Submit a new project for community voting
(define-public (submit-project (title (string-ascii 100))
                              (description (string-ascii 500))
                              (category (string-ascii 50)))
  (let
    (
      (project-id (var-get next-project-id))
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> (len category) u0) err-invalid-input)

    (map-set projects
      { project-id: project-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        category: category,
        submission-block: block-height,
        vote-count: u0,
        total-vote-weight: u0,
        status: "active"
      }
    )

    (var-set next-project-id (+ project-id u1))
    (ok project-id)
  )
)

;; Vote on a project (reputation-weighted voting)
(define-public (vote-on-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (voter-reputation (default-to u0 (get reputation (map-get? user-reputation { user: tx-sender }))))
      (existing-vote (map-get? votes { project-id: project-id, voter: tx-sender }))
      (submission-block (get submission-block project))
      (vote-weight (max u1 voter-reputation))
    )

    ;; Check if voting is still open
    (asserts! (< (- block-height submission-block) (var-get voting-period)) err-voting-closed)
    (asserts! (is-eq (get status project) "active") err-voting-closed)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (>= voter-reputation (var-get min-reputation-to-vote)) err-insufficient-reputation)

    ;; Record the vote
    (map-set votes
      { project-id: project-id, voter: tx-sender }
      { vote-weight: vote-weight, block-height: block-height }
    )

    ;; Update project vote statistics
    (map-set projects
      { project-id: project-id }
      (merge project {
        vote-count: (+ (get vote-count project) u1),
        total-vote-weight: (+ (get total-vote-weight project) vote-weight)
      })
    )

    ;; Increase voter's reputation for participating
    (map-set user-reputation
      { user: tx-sender }
      { reputation: (+ voter-reputation u1) }
    )

    (ok true)
  )
)

;; Create a new award/prize (only contract owner)
(define-public (create-award (name (string-ascii 100))
                            (description (string-ascii 300))
                            (prize-amount uint))
  (let
    (
      (award-id (var-get next-award-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> prize-amount u0) err-invalid-input)

    (map-set awards
      { award-id: award-id }
      {
        name: name,
        description: description,
        prize-amount: prize-amount,
        sponsor: tx-sender,
        active: true
      }
    )

    (var-set next-award-id (+ award-id u1))
    (ok award-id)
  )
)

;; Award a project (only contract owner)
(define-public (award-project (project-id uint) (award-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (award (unwrap! (map-get? awards { award-id: award-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active award) err-not-found)
    (asserts! (is-eq (get status project) "active") err-invalid-input)

    ;; Mark project as awarded
    (map-set projects
      { project-id: project-id }
      (merge project { status: "awarded" })
    )

    ;; Record the award
    (map-set project-awards
      { project-id: project-id, award-id: award-id }
      { awarded: true, award-block: block-height }
    )

    ;; Increase creator's reputation significantly
    (let
      (
        (creator (get creator project))
        (current-reputation (default-to u0 (get reputation (map-get? user-reputation { user: creator }))))
      )
      (map-set user-reputation
        { user: creator }
        { reputation: (+ current-reputation u50) }
      )
    )

    (ok true)
  )
)

;; Close voting on a project (only contract owner)
(define-public (close-voting (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status project) "active") err-invalid-input)

    (map-set projects
      { project-id: project-id }
      (merge project { status: "closed" })
    )

    (ok true)
  )
)

;; Admin function to boost user reputation
(define-public (boost-user-reputation (user principal) (amount uint))
  (let
    (
      (current-reputation (default-to u0 (get reputation (map-get? user-reputation { user: user }))))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-input)

    (map-set user-reputation
      { user: user }
      { reputation: (+ current-reputation amount) }
    )

    (ok true)
  )
)

;; read only functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (default-to u0 (get reputation (map-get? user-reputation { user: user })))
)

;; Get vote details
(define-read-only (get-vote (project-id uint) (voter principal))
  (map-get? votes { project-id: project-id, voter: voter })
)

;; Get award details
(define-read-only (get-award (award-id uint))
  (map-get? awards { award-id: award-id })
)

;; Check if project was awarded
(define-read-only (get-project-award (project-id uint) (award-id uint))
  (map-get? project-awards { project-id: project-id, award-id: award-id })
)

;; Get voting period setting
(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Get minimum reputation requirement
(define-read-only (get-min-reputation-to-vote)
  (var-get min-reputation-to-vote)
)

;; Get next project ID
(define-read-only (get-next-project-id)
  (var-get next-project-id)
)

;; Get next award ID
(define-read-only (get-next-award-id)
  (var-get next-award-id)
)

;; Check if user can vote (has sufficient reputation)
(define-read-only (can-user-vote (user principal))
  (>= (get-user-reputation user) (var-get min-reputation-to-vote))
)

;; private functions

;; Helper function to get maximum of two values
(define-private (max (a uint) (b uint))
  (if (> a b) a b)
)
