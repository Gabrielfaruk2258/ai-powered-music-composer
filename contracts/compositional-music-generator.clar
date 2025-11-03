;; Compositional Music Generator Contract
;; Generates original melodies, chord progressions, and rhythmic patterns

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-params (err u103))
(define-constant err-unauthorized (err u104))

;; Genre constants
(define-constant GENRE-CLASSICAL u1)
(define-constant GENRE-JAZZ u2)
(define-constant GENRE-ROCK u3)
(define-constant GENRE-EDM u4)
(define-constant GENRE-WORLD u5)

;; Mood constants
(define-constant MOOD-HAPPY u1)
(define-constant MOOD-SAD u2)
(define-constant MOOD-ENERGETIC u3)
(define-constant MOOD-CALM u4)
(define-constant MOOD-DRAMATIC u5)

;; Structure constants
(define-constant STRUCTURE-VERSE u1)
(define-constant STRUCTURE-CHORUS u2)
(define-constant STRUCTURE-BRIDGE u3)
(define-constant STRUCTURE-INTRO u4)
(define-constant STRUCTURE-OUTRO u5)

;; Data Variables
(define-data-var composition-counter uint u0)
(define-data-var total-generations uint u0)

;; Data Maps
(define-map compositions
  { composition-id: uint }
  {
    creator: principal,
    genre: uint,
    mood: uint,
    tempo: uint,
    duration: uint,
    key-signature: (string-ascii 10),
    time-signature: (string-ascii 10),
    created-at: uint,
    active: bool
  }
)

(define-map composition-structures
  { composition-id: uint, structure-index: uint }
  {
    structure-type: uint,
    duration: uint,
    melody-pattern: (string-ascii 100),
    chord-progression: (string-ascii 100),
    rhythm-pattern: (string-ascii 100)
  }
)

(define-map melody-patterns
  { pattern-id: uint }
  {
    genre: uint,
    complexity: uint,
    pattern-data: (string-ascii 200),
    note-count: uint
  }
)

(define-map chord-progressions
  { progression-id: uint }
  {
    genre: uint,
    chord-sequence: (string-ascii 150),
    complexity: uint
  }
)

(define-map user-compositions
  { user: principal, index: uint }
  { composition-id: uint }
)

(define-map user-composition-count
  { user: principal }
  { count: uint }
)

;; Private Functions

(define-private (is-valid-genre (genre uint))
  (and (>= genre u1) (<= genre u5))
)

(define-private (is-valid-mood (mood uint))
  (and (>= mood u1) (<= mood u5))
)

(define-private (is-valid-structure (structure uint))
  (and (>= structure u1) (<= structure u5))
)

(define-private (is-valid-tempo (tempo uint))
  (and (>= tempo u40) (<= tempo u200))
)

(define-private (increment-user-count (user principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-composition-count { user: user }))))
    )
    (map-set user-composition-count
      { user: user }
      { count: (+ current-count u1) }
    )
  )
)

;; Public Functions

(define-public (create-composition (genre uint) (mood uint) (tempo uint) (duration uint) (key-sig (string-ascii 10)) (time-sig (string-ascii 10)))
  (let
    (
      (composition-id (+ (var-get composition-counter) u1))
    )
    (asserts! (is-valid-genre genre) err-invalid-params)
    (asserts! (is-valid-mood mood) err-invalid-params)
    (asserts! (is-valid-tempo tempo) err-invalid-params)
    (asserts! (> duration u0) err-invalid-params)
    
    (map-set compositions
      { composition-id: composition-id }
      {
        creator: tx-sender,
        genre: genre,
        mood: mood,
        tempo: tempo,
        duration: duration,
        key-signature: key-sig,
        time-signature: time-sig,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    (var-set composition-counter composition-id)
    (var-set total-generations (+ (var-get total-generations) u1))
    (increment-user-count tx-sender)
    
    (let
      (
        (user-count (default-to u0 (get count (map-get? user-composition-count { user: tx-sender }))))
      )
      (map-set user-compositions
        { user: tx-sender, index: (- user-count u1) }
        { composition-id: composition-id }
      )
    )
    
    (ok composition-id)
  )
)

(define-public (add-composition-structure (composition-id uint) (structure-index uint) (structure-type uint) (struct-duration uint) (melody (string-ascii 100)) (chords (string-ascii 100)) (rhythm (string-ascii 100)))
  (let
    (
      (composition (unwrap! (map-get? compositions { composition-id: composition-id }) err-not-found))
    )
    (asserts! (is-eq (get creator composition) tx-sender) err-unauthorized)
    (asserts! (is-valid-structure structure-type) err-invalid-params)
    (asserts! (> struct-duration u0) err-invalid-params)
    
    (map-set composition-structures
      { composition-id: composition-id, structure-index: structure-index }
      {
        structure-type: structure-type,
        duration: struct-duration,
        melody-pattern: melody,
        chord-progression: chords,
        rhythm-pattern: rhythm
      }
    )
    
    (ok true)
  )
)

(define-public (register-melody-pattern (pattern-id uint) (genre uint) (complexity uint) (pattern-data (string-ascii 200)) (note-count uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-genre genre) err-invalid-params)
    (asserts! (> complexity u0) err-invalid-params)
    (asserts! (> note-count u0) err-invalid-params)
    
    (map-set melody-patterns
      { pattern-id: pattern-id }
      {
        genre: genre,
        complexity: complexity,
        pattern-data: pattern-data,
        note-count: note-count
      }
    )
    
    (ok true)
  )
)

(define-public (register-chord-progression (progression-id uint) (genre uint) (chord-sequence (string-ascii 150)) (complexity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-genre genre) err-invalid-params)
    (asserts! (> complexity u0) err-invalid-params)
    
    (map-set chord-progressions
      { progression-id: progression-id }
      {
        genre: genre,
        chord-sequence: chord-sequence,
        complexity: complexity
      }
    )
    
    (ok true)
  )
)

(define-public (deactivate-composition (composition-id uint))
  (let
    (
      (composition (unwrap! (map-get? compositions { composition-id: composition-id }) err-not-found))
    )
    (asserts! (is-eq (get creator composition) tx-sender) err-unauthorized)
    
    (map-set compositions
      { composition-id: composition-id }
      (merge composition { active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-composition (composition-id uint))
  (map-get? compositions { composition-id: composition-id })
)

(define-read-only (get-composition-structure (composition-id uint) (structure-index uint))
  (map-get? composition-structures { composition-id: composition-id, structure-index: structure-index })
)

(define-read-only (get-melody-pattern (pattern-id uint))
  (map-get? melody-patterns { pattern-id: pattern-id })
)

(define-read-only (get-chord-progression (progression-id uint))
  (map-get? chord-progressions { progression-id: progression-id })
)

(define-read-only (get-user-composition (user principal) (index uint))
  (map-get? user-compositions { user: user, index: index })
)

(define-read-only (get-user-composition-count (user principal))
  (default-to u0 (get count (map-get? user-composition-count { user: user })))
)

(define-read-only (get-total-compositions)
  (var-get composition-counter)
)

(define-read-only (get-total-generations)
  (var-get total-generations)
)

(define-read-only (get-contract-owner)
  contract-owner
)


;; title: compositional-music-generator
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

