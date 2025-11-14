;; DesignProof - Blockchain Design Registry Contract
;; Prevents plagiarism disputes through immutable design registration

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-design-inactive (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-invalid-hash (err u107))
(define-constant err-design-limit-reached (err u108))
(define-constant err-invalid-license (err u109))

;; Data Variables
(define-data-var design-nonce uint u0)
(define-data-var platform-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var total-designs-registered uint u0)
(define-data-var total-transfers uint u0)
(define-data-var contract-active bool true)

;; Data Maps

;; Main design registry - stores all design information
(define-map designs
  { design-id: uint }
  {
    owner: principal,
    design-hash: (buff 32),
    title: (string-ascii 100),
    description: (string-utf8 500),
    category: (string-ascii 50),
    registered-at: uint,
    license-type: (string-ascii 50),
    active: bool,
    transfer-count: uint,
    last-modified: uint
  }
)

;; Hash to design ID mapping for duplicate detection
(define-map hash-to-design
  { design-hash: (buff 32) }
  { design-id: uint }
)

;; Owner's design portfolio
(define-map owner-design-list
  { owner: principal, index: uint }
  { design-id: uint }
)

;; Track number of designs per owner
(define-map owner-design-count
  { owner: principal }
  { count: uint }
)

;; Transfer history for audit trail
(define-map transfer-history
  { design-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transferred-at: uint,
    block-height: uint
  }
)

;; License change history
(define-map license-history
  { design-id: uint, change-index: uint }
  {
    old-license: (string-ascii 50),
    new-license: (string-ascii 50),
    changed-by: principal,
    changed-at: uint
  }
)

;; Verification logs
(define-map verification-log
  { design-id: uint, verification-index: uint }
  {
    verifier: principal,
    verified-at: uint,
    hash-matched: bool
  }
)

;; Design metadata extensions
(define-map design-metadata
  { design-id: uint }
  {
    file-type: (string-ascii 20),
    file-size: uint,
    resolution: (string-ascii 30),
    color-mode: (string-ascii 20),
    tags: (list 10 (string-ascii 30))
  }
)

;; Collaboration records
(define-map design-collaborators
  { design-id: uint, collaborator: principal }
  {
    role: (string-ascii 30),
    added-at: uint,
    active: bool
  }
)

;; Private Functions

;; Validate design hash format
(define-private (is-valid-hash (hash (buff 32)))
  (> (len hash) u0)
)

;; Validate string is not empty
(define-private (is-valid-string (str (string-ascii 100)))
  (> (len str) u0)
)

;; Get next design ID
(define-private (get-next-design-id)
  (let ((current-nonce (var-get design-nonce)))
    (var-set design-nonce (+ current-nonce u1))
    current-nonce
  )
)

;; Increment owner's design count
(define-private (increment-owner-count (owner principal))
  (let (
    (current-count (default-to u0 (get count (map-get? owner-design-count { owner: owner }))))
  )
    (map-set owner-design-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    (ok current-count)
  )
)

;; Decrement owner's design count
(define-private (decrement-owner-count (owner principal))
  (let (
    (current-count (default-to u0 (get count (map-get? owner-design-count { owner: owner }))))
  )
    (if (> current-count u0)
      (begin
        (map-set owner-design-count
          { owner: owner }
          { count: (- current-count u1) }
        )
        (ok true)
      )
      (ok false)
    )
  )
)

;; Check if design exists and is active
(define-private (is-design-active (design-id uint))
  (match (map-get? designs { design-id: design-id })
    design (get active design)
    false
  )
)

;; Get design owner
(define-private (get-design-owner (design-id uint))
  (match (map-get? designs { design-id: design-id })
    design (some (get owner design))
    none
  )
)

;; Public Functions

;; Register a new design
(define-public (register-design 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (category (string-ascii 50))
  (design-hash (buff 32))
  (license-type (string-ascii 50))
)
  (let (
    (design-id (get-next-design-id))
    (caller tx-sender)
  )
    ;; Validations
    (asserts! (var-get contract-active) err-design-inactive)
    (asserts! (is-valid-hash design-hash) err-invalid-hash)
    (asserts! (is-valid-string title) err-invalid-input)
    (asserts! (is-none (map-get? hash-to-design { design-hash: design-hash })) err-already-exists)
    
    ;; Store design information
    (map-set designs
      { design-id: design-id }
      {
        owner: caller,
        design-hash: design-hash,
        title: title,
        description: description,
        category: category,
        registered-at: stacks-block-height,
        license-type: license-type,
        active: true,
        transfer-count: u0,
        last-modified: stacks-block-height
      }
    )
    
    ;; Map hash to design ID
    (map-set hash-to-design
      { design-hash: design-hash }
      { design-id: design-id }
    )
    
    ;; Update owner's design list
    (let (
      (owner-index (unwrap! (increment-owner-count caller) err-invalid-input))
    )
      (map-set owner-design-list
        { owner: caller, index: owner-index }
        { design-id: design-id }
      )
      (var-set total-designs-registered (+ (var-get total-designs-registered) u1))
      (ok design-id)
    )
  )
)

;; Transfer design ownership
(define-public (transfer-design (design-id uint) (new-owner principal))
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
    (transfer-count (get transfer-count design))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (get active design) err-design-inactive)
    (asserts! (not (is-eq current-owner new-owner)) err-invalid-input)
    
    ;; Record transfer in history
    (map-set transfer-history
      { design-id: design-id, transfer-index: transfer-count }
      {
        from-owner: current-owner,
        to-owner: new-owner,
        transferred-at: stacks-block-height,
        block-height: stacks-block-height
      }
    )
    
    ;; Update design owner
    (map-set designs
      { design-id: design-id }
      (merge design {
        owner: new-owner,
        transfer-count: (+ transfer-count u1),
        last-modified: stacks-block-height
      })
    )
    
    ;; Update owner counts and lists
    (unwrap! (decrement-owner-count current-owner) err-transfer-failed)
    (let (
      (new-owner-index (unwrap! (increment-owner-count new-owner) err-transfer-failed))
    )
      (map-set owner-design-list
        { owner: new-owner, index: new-owner-index }
        { design-id: design-id }
      )
      (var-set total-transfers (+ (var-get total-transfers) u1))
      (ok true)
    )
  )
)

;; Update design license
(define-public (update-license (design-id uint) (new-license (string-ascii 50)))
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
    (old-license (get license-type design))
    (transfer-count (get transfer-count design))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (get active design) err-design-inactive)
    (asserts! (is-valid-string new-license) err-invalid-license)
    
    ;; Record license change
    (map-set license-history
      { design-id: design-id, change-index: transfer-count }
      {
        old-license: old-license,
        new-license: new-license,
        changed-by: tx-sender,
        changed-at: stacks-block-height
      }
    )
    
    ;; Update license
    (map-set designs
      { design-id: design-id }
      (merge design {
        license-type: new-license,
        last-modified: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Verify design authenticity by comparing hash
(define-public (verify-design (design-id uint) (provided-hash (buff 32)))
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (stored-hash (get design-hash design))
    (matches (is-eq stored-hash provided-hash))
    (verification-count (get transfer-count design))
  )
    ;; Log verification attempt
    (map-set verification-log
      { design-id: design-id, verification-index: verification-count }
      {
        verifier: tx-sender,
        verified-at: stacks-block-height,
        hash-matched: matches
      }
    )
    
    (ok matches)
  )
)

;; Deactivate design (soft delete)
(define-public (deactivate-design (design-id uint))
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (get active design) err-design-inactive)
    
    ;; Deactivate design
    (map-set designs
      { design-id: design-id }
      (merge design {
        active: false,
        last-modified: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Reactivate design
(define-public (reactivate-design (design-id uint))
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (not (get active design)) err-invalid-input)
    
    ;; Reactivate design
    (map-set designs
      { design-id: design-id }
      (merge design {
        active: true,
        last-modified: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Add design metadata
(define-public (add-design-metadata
  (design-id uint)
  (file-type (string-ascii 20))
  (file-size uint)
  (resolution (string-ascii 30))
  (color-mode (string-ascii 20))
  (tags (list 10 (string-ascii 30)))
)
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (get active design) err-design-inactive)
    
    ;; Store metadata
    (map-set design-metadata
      { design-id: design-id }
      {
        file-type: file-type,
        file-size: file-size,
        resolution: resolution,
        color-mode: color-mode,
        tags: tags
      }
    )
    
    (ok true)
  )
)

;; Add collaborator to design
(define-public (add-collaborator
  (design-id uint)
  (collaborator principal)
  (role (string-ascii 30))
)
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    (asserts! (get active design) err-design-inactive)
    (asserts! (not (is-eq collaborator current-owner)) err-invalid-input)
    
    ;; Add collaborator
    (map-set design-collaborators
      { design-id: design-id, collaborator: collaborator }
      {
        role: role,
        added-at: stacks-block-height,
        active: true
      }
    )
    
    (ok true)
  )
)

;; Remove collaborator
(define-public (remove-collaborator (design-id uint) (collaborator principal))
  (let (
    (design (unwrap! (map-get? designs { design-id: design-id }) err-not-found))
    (current-owner (get owner design))
    (collab-record (unwrap! (map-get? design-collaborators { design-id: design-id, collaborator: collaborator }) err-not-found))
  )
    ;; Validations
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    
    ;; Deactivate collaborator
    (map-set design-collaborators
      { design-id: design-id, collaborator: collaborator }
      (merge collab-record { active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get design information
(define-read-only (get-design-info (design-id uint))
  (ok (map-get? designs { design-id: design-id }))
)

;; Get design by hash
(define-read-only (get-design-by-hash (design-hash (buff 32)))
  (match (map-get? hash-to-design { design-hash: design-hash })
    record (ok (some (get design-id record)))
    (ok none)
  )
)

;; Get owner's design at index
(define-read-only (get-owner-design-at-index (owner principal) (index uint))
  (ok (map-get? owner-design-list { owner: owner, index: index }))
)

;; Get owner's total design count
(define-read-only (get-owner-design-count (owner principal))
  (ok (default-to u0 (get count (map-get? owner-design-count { owner: owner }))))
)

;; Get transfer history
(define-read-only (get-transfer-history (design-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { design-id: design-id, transfer-index: transfer-index }))
)

;; Get license history
(define-read-only (get-license-history (design-id uint) (change-index uint))
  (ok (map-get? license-history { design-id: design-id, change-index: change-index }))
)

;; Get verification log
(define-read-only (get-verification-log (design-id uint) (verification-index uint))
  (ok (map-get? verification-log { design-id: design-id, verification-index: verification-index }))
)

;; Get design metadata
(define-read-only (get-design-metadata (design-id uint))
  (ok (map-get? design-metadata { design-id: design-id }))
)

;; Get collaborator info
(define-read-only (get-collaborator-info (design-id uint) (collaborator principal))
  (ok (map-get? design-collaborators { design-id: design-id, collaborator: collaborator }))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-designs: (var-get total-designs-registered),
    total-transfers: (var-get total-transfers),
    next-design-id: (var-get design-nonce),
    contract-active: (var-get contract-active)
  })
)

;; Get current platform fee
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee))
)

;; Check if design is active
(define-read-only (is-design-active-check (design-id uint))
  (ok (is-design-active design-id))
)

;; Administrative Functions (contract owner only)

;; Toggle contract active status
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; Update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-fee new-fee)
    (ok true)
  )
)

;; title: design-proof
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

