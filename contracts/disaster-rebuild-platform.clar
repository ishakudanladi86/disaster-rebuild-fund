;; Disaster Rebuilding Crowdfunding Platform
;; A transparent blockchain-based platform for funding and tracking disaster recovery projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-project-closed (err u105))
(define-constant err-project-active (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-milestone-incomplete (err u108))
(define-constant err-already-voted (err u109))
(define-constant err-invalid-milestone (err u110))
(define-constant err-deadline-passed (err u111))
(define-constant err-goal-not-reached (err u112))
(define-constant err-already-claimed (err u113))
(define-constant err-invalid-percentage (err u114))
(define-constant err-milestone-not-approved (err u115))
(define-constant err-no-contribution (err u116))

;; Data Variables
(define-data-var project-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee
(define-data-var minimum-vote-percentage uint u51) ;; 51% required for approval
(define-data-var platform-paused bool false)

;; Data Maps

;; Project storage
(define-map projects
  uint
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-goal: uint,
    total-raised: uint,
    deadline: uint,
    created-at: uint,
    status: (string-ascii 20),
    total-milestones: uint,
    completed-milestones: uint,
    emergency-status: bool,
    total-withdrawn: uint
  }
)

;; Milestone storage
(define-map milestones
  { project-id: uint, milestone-id: uint }
  {
    description: (string-ascii 300),
    funding-percentage: uint,
    target-date: uint,
    evidence-url: (string-ascii 200),
    status: (string-ascii 20),
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    approved: bool,
    funds-released: bool
  }
)

;; Contributor shares
(define-map contributions
  { project-id: uint, contributor: principal }
  {
    amount: uint,
    shares: uint,
    last-vote-milestone: uint,
    refund-claimed: bool
  }
)

;; Project total shares
(define-map project-shares
  uint
  { total-shares: uint }
)

;; Voting records
(define-map votes
  { project-id: uint, milestone-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Project contributor count
(define-map project-contributors
  uint
  { count: uint }
)

;; Read-only functions

(define-read-only (get-project (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-milestone (project-id uint) (milestone-id uint))
  (map-get? milestones { project-id: project-id, milestone-id: milestone-id })
)

(define-read-only (get-contribution (project-id uint) (contributor principal))
  (map-get? contributions { project-id: project-id, contributor: contributor })
)

(define-read-only (get-project-shares (project-id uint))
  (default-to { total-shares: u0 } (map-get? project-shares project-id))
)

(define-read-only (get-vote (project-id uint) (milestone-id uint) (voter principal))
  (map-get? votes { project-id: project-id, milestone-id: milestone-id, voter: voter })
)

(define-read-only (get-platform-status)
  {
    paused: (var-get platform-paused),
    total-projects: (var-get project-nonce),
    platform-fee: (var-get platform-fee-percentage),
    min-vote-percentage: (var-get minimum-vote-percentage)
  }
)

(define-read-only (get-contributor-count (project-id uint))
  (default-to { count: u0 } (map-get? project-contributors project-id))
)

(define-read-only (calculate-voting-power (project-id uint) (contributor principal))
  (let
    (
      (contribution-data (unwrap! (get-contribution project-id contributor) u0))
      (shares (get shares contribution-data))
      (total-shares-data (get-project-shares project-id))
      (total (get total-shares total-shares-data))
    )
    (if (> total u0)
      (/ (* shares u100) total)
      u0
    )
  )
)

;; Private functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (is-project-owner (project-id uint) (caller principal))
  (match (get-project project-id)
    project (is-eq (get owner project) caller)
    false
  )
)

(define-private (is-project-active (project-id uint))
  (match (get-project project-id)
    project (is-eq (get status project) "active")
    false
  )
)

(define-private (has-project-ended (project-id uint) (current-height uint))
  (match (get-project project-id)
    project (>= current-height (get deadline project))
    true
  )
)

;; Public functions

(define-public (create-project 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-goal uint)
  (duration uint)
  (emergency bool)
)
  (let
    (
      (project-id (var-get project-nonce))
      (current-height stacks-block-height)
    )
    (asserts! (not (var-get platform-paused)) err-unauthorized)
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> duration u0) err-invalid-amount)
    
    (map-set projects project-id
      {
        owner: tx-sender,
        title: title,
        description: description,
        funding-goal: funding-goal,
        total-raised: u0,
        deadline: (+ current-height duration),
        created-at: current-height,
        status: "active",
        total-milestones: u0,
        completed-milestones: u0,
        emergency-status: emergency,
        total-withdrawn: u0
      }
    )
    
    (map-set project-shares project-id { total-shares: u0 })
    (map-set project-contributors project-id { count: u0 })
    (var-set project-nonce (+ project-id u1))
    (ok project-id)
  )
)

(define-public (add-milestone
  (project-id uint)
  (description (string-ascii 300))
  (funding-percentage uint)
  (target-date uint)
)
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (milestone-id (get total-milestones project))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) "active") err-project-closed)
    (asserts! (and (> funding-percentage u0) (<= funding-percentage u100)) err-invalid-percentage)
    (asserts! (> target-date stacks-block-height) err-invalid-amount)
    
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      {
        description: description,
        funding-percentage: funding-percentage,
        target-date: target-date,
        evidence-url: "",
        status: "pending",
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        approved: false,
        funds-released: false
      }
    )
    
    (map-set projects project-id
      (merge project { total-milestones: (+ milestone-id u1) })
    )
    
    (ok milestone-id)
  )
)

(define-public (contribute (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (current-contribution (default-to 
        { amount: u0, shares: u0, last-vote-milestone: u0, refund-claimed: false }
        (get-contribution project-id tx-sender)
      ))
      (current-shares (get-project-shares project-id))
      (contributor-data (get-contributor-count project-id))
    )
    (asserts! (not (var-get platform-paused)) err-unauthorized)
    (asserts! (is-project-active project-id) err-project-closed)
    (asserts! (not (has-project-ended project-id stacks-block-height)) err-deadline-passed)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update contribution
    (map-set contributions
      { project-id: project-id, contributor: tx-sender }
      {
        amount: (+ (get amount current-contribution) amount),
        shares: (+ (get shares current-contribution) amount),
        last-vote-milestone: (get last-vote-milestone current-contribution),
        refund-claimed: false
      }
    )
    
    ;; Update project shares
    (map-set project-shares project-id
      { total-shares: (+ (get total-shares current-shares) amount) }
    )
    
    ;; Update contributor count if first contribution
    (if (is-eq (get amount current-contribution) u0)
      (map-set project-contributors project-id
        { count: (+ (get count contributor-data) u1) }
      )
      true
    )
    
    ;; Update project total raised
    (map-set projects project-id
      (merge project { total-raised: (+ (get total-raised project) amount) })
    )
    
    (ok true)
  )
)

(define-public (submit-milestone-evidence
  (project-id uint)
  (milestone-id uint)
  (evidence-url (string-ascii 200))
)
  (let
    (
      (milestone (unwrap! (get-milestone project-id milestone-id) err-not-found))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status milestone) "pending") err-already-claimed)
    
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone 
        {
          evidence-url: evidence-url,
          status: "under-review"
        }
      )
    )
    
    (ok true)
  )
)

(define-public (vote-on-milestone
  (project-id uint)
  (milestone-id uint)
  (approve bool)
)
  (let
    (
      (milestone (unwrap! (get-milestone project-id milestone-id) err-not-found))
      (contribution (unwrap! (get-contribution project-id tx-sender) err-no-contribution))
      (voter-shares (get shares contribution))
      (existing-vote (get-vote project-id milestone-id tx-sender))
    )
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-eq (get status milestone) "under-review") err-milestone-incomplete)
    (asserts! (> voter-shares u0) err-no-contribution)
    
    ;; Record vote
    (map-set votes
      { project-id: project-id, milestone-id: milestone-id, voter: tx-sender }
      { vote: approve, voted-at: stacks-block-height }
    )
    
    ;; Update milestone votes
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone
        {
          votes-for: (if approve (+ (get votes-for milestone) voter-shares) (get votes-for milestone)),
          votes-against: (if approve (get votes-against milestone) (+ (get votes-against milestone) voter-shares)),
          total-voters: (+ (get total-voters milestone) u1)
        }
      )
    )
    
    ;; Update last vote milestone
    (map-set contributions
      { project-id: project-id, contributor: tx-sender }
      (merge contribution { last-vote-milestone: milestone-id })
    )
    
    (ok true)
  )
)

(define-public (finalize-milestone-vote (project-id uint) (milestone-id uint))
  (let
    (
      (milestone (unwrap! (get-milestone project-id milestone-id) err-not-found))
      (project (unwrap! (get-project project-id) err-not-found))
      (total-shares-data (get-project-shares project-id))
      (total-shares (get total-shares total-shares-data))
      (votes-for (get votes-for milestone))
      (votes-against (get votes-against milestone))
      (approval-threshold (/ (* total-shares (var-get minimum-vote-percentage)) u100))
    )
    (asserts! (is-eq (get status milestone) "under-review") err-milestone-incomplete)
    (asserts! (>= (+ votes-for votes-against) approval-threshold) err-insufficient-funds)
    
    (let
      ((approved (> votes-for votes-against)))
      
      (map-set milestones
        { project-id: project-id, milestone-id: milestone-id }
        (merge milestone
          {
            approved: approved,
            status: (if approved "approved" "rejected")
          }
        )
      )
      
      (if approved
        (map-set projects project-id
          (merge project { completed-milestones: (+ (get completed-milestones project) u1) })
        )
        true
      )
      
      (ok approved)
    )
  )
)

(define-public (withdraw-milestone-funds (project-id uint) (milestone-id uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (milestone (unwrap! (get-milestone project-id milestone-id) err-not-found))
      (funding-amount (/ (* (get total-raised project) (get funding-percentage milestone)) u100))
      (platform-fee (calculate-platform-fee funding-amount))
      (owner-amount (- funding-amount platform-fee))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (get approved milestone) err-milestone-not-approved)
    (asserts! (not (get funds-released milestone)) err-already-claimed)
    (asserts! (>= (get total-raised project) (get funding-goal project)) err-goal-not-reached)
    
    ;; Transfer funds to project owner
    (try! (as-contract (stx-transfer? owner-amount tx-sender (get owner project))))
    
    ;; Transfer platform fee
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
    
    ;; Update milestone
    (map-set milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { funds-released: true })
    )
    
    ;; Update project withdrawn amount
    (map-set projects project-id
      (merge project { total-withdrawn: (+ (get total-withdrawn project) funding-amount) })
    )
    
    (ok owner-amount)
  )
)

(define-public (cancel-project (project-id uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (is-project-active project-id) err-project-closed)
    (asserts! (is-eq (get total-withdrawn project) u0) err-already-claimed)
    
    (map-set projects project-id
      (merge project { status: "cancelled" })
    )
    
    (ok true)
  )
)

(define-public (claim-refund (project-id uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
      (contribution (unwrap! (get-contribution project-id tx-sender) err-no-contribution))
      (refund-amount (get amount contribution))
    )
    (asserts! (or 
      (is-eq (get status project) "cancelled")
      (and 
        (has-project-ended project-id stacks-block-height)
        (< (get total-raised project) (get funding-goal project))
      )
    ) err-project-active)
    (asserts! (not (get refund-claimed contribution)) err-already-claimed)
    (asserts! (> refund-amount u0) err-invalid-amount)
    
    ;; Transfer refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
    
    ;; Mark as claimed
    (map-set contributions
      { project-id: project-id, contributor: tx-sender }
      (merge contribution { refund-claimed: true })
    )
    
    (ok refund-amount)
  )
)

(define-public (complete-project (project-id uint))
  (let
    (
      (project (unwrap! (get-project project-id) err-not-found))
    )
    (asserts! (is-project-owner project-id tx-sender) err-unauthorized)
    (asserts! (is-project-active project-id) err-project-closed)
    (asserts! (is-eq (get completed-milestones project) (get total-milestones project)) err-milestone-incomplete)
    
    (map-set projects project-id
      (merge project { status: "completed" })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-percentage)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (set-minimum-vote-percentage (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> new-percentage u0) (<= new-percentage u100)) err-invalid-percentage)
    (var-set minimum-vote-percentage new-percentage)
    (ok true)
  )
)

(define-public (toggle-platform-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-paused (not (var-get platform-paused)))
    (ok (var-get platform-paused))
  )
)

;; title: disaster-rebuild-platform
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

