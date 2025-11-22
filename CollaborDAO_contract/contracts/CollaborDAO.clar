;; title: CollaborDAO
;; version: 1.0.0
;; summary: Creative collaboration voting contract for artist booking and partnership decisions
;; description: Community-driven curation platform enabling voting on artist bookings,
;;              performance partnerships, and reputation-based governance

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-voting-active (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-insufficient-reputation (err u107))
(define-constant err-invalid-proposal (err u108))

;; Minimum reputation required to create proposals
(define-constant min-reputation-to-propose u100)

;; Voting duration in blocks (~10 days at 10 min/block)
(define-constant voting-duration u1440)

;; data vars
(define-data-var proposal-nonce uint u0)

;; data maps

;; Member reputation scores
(define-map member-reputation
    principal
    uint
)

;; Artist profiles
(define-map artists
    principal
    {
        name: (string-ascii 50),
        genre: (string-ascii 30),
        approved: bool,
        total-votes: uint,
        reputation-score: uint
    }
)

;; Booking proposals
(define-map booking-proposals
    uint
    {
        artist: principal,
        proposer: principal,
        venue: (string-ascii 100),
        event-date: uint,
        budget: uint,
        description: (string-utf8 500),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        approved: bool
    }
)

;; Partnership proposals
(define-map partnership-proposals
    uint
    {
        partner-a: principal,
        partner-b: principal,
        proposer: principal,
        collaboration-type: (string-ascii 50),
        description: (string-utf8 500),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        approved: bool
    }
)

;; Track voting records for booking proposals
(define-map booking-votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voting-power: uint}
)

;; Track voting records for partnership proposals
(define-map partnership-votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voting-power: uint}
)

;; Approved partnerships
(define-map partnerships
    {partner-a: principal, partner-b: principal}
    {
        collaboration-type: (string-ascii 50),
        created-at: uint,
        active: bool
    }
)

;; public functions

;; Register a new artist profile
(define-public (register-artist (name (string-ascii 50)) (genre (string-ascii 30)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? artists caller)) err-already-exists)
        (ok (map-set artists caller
            {
                name: name,
                genre: genre,
                approved: false,
                total-votes: u0,
                reputation-score: u50
            }
        ))
    )
)

;; Update artist profile
(define-public (update-artist-profile (name (string-ascii 50)) (genre (string-ascii 30)))
    (let
        (
            (caller tx-sender)
            (artist-data (unwrap! (map-get? artists caller) err-not-found))
        )
        (ok (map-set artists caller
            (merge artist-data {name: name, genre: genre})
        ))
    )
)

;; Award reputation to a member (only contract owner)
(define-public (award-reputation (member principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let
            (
                (current-rep (default-to u0 (map-get? member-reputation member)))
            )
            (ok (map-set member-reputation member (+ current-rep amount)))
        )
    )
)

;; Create a booking proposal
(define-public (create-booking-proposal
    (artist principal)
    (venue (string-ascii 100))
    (event-date uint)
    (budget uint)
    (description (string-utf8 500)))
    (let
        (
            (proposer-rep (default-to u0 (map-get? member-reputation tx-sender)))
            (proposal-id (var-get proposal-nonce))
        )
        (asserts! (>= proposer-rep min-reputation-to-propose) err-insufficient-reputation)
        (asserts! (is-some (map-get? artists artist)) err-not-found)

        (map-set booking-proposals proposal-id
            {
                artist: artist,
                proposer: tx-sender,
                venue: venue,
                event-date: event-date,
                budget: budget,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height voting-duration),
                executed: false,
                approved: false
            }
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a booking proposal
(define-public (vote-on-booking (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? booking-proposals proposal-id) err-not-found))
            (voter-rep (default-to u10 (map-get? member-reputation tx-sender)))
            (existing-vote (map-get? booking-votes {proposal-id: proposal-id, voter: tx-sender}))
        )
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (< stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Record the vote
        (map-set booking-votes
            {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, voting-power: voter-rep}
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set booking-proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-rep)})
            )
            (map-set booking-proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-rep)})
            )
        )
        (ok true)
    )
)

;; Execute a booking proposal after voting ends
(define-public (execute-booking-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? booking-proposals proposal-id) err-not-found))
            (artist-data (unwrap! (map-get? artists (get artist proposal)) err-not-found))
        )
        (asserts! (>= stacks-block-height (get end-block proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-invalid-proposal)

        (let
            (
                (approved (> (get votes-for proposal) (get votes-against proposal)))
            )
            ;; Mark proposal as executed
            (map-set booking-proposals proposal-id
                (merge proposal {executed: true, approved: approved})
            )

            ;; If approved, update artist status and award reputation
            (if approved
                (begin
                    (map-set artists (get artist proposal)
                        (merge artist-data
                            {
                                approved: true,
                                total-votes: (+ (get total-votes artist-data) u1),
                                reputation-score: (+ (get reputation-score artist-data) u10)
                            }
                        )
                    )
                    ;; Award reputation to proposer
                    (let
                        (
                            (proposer-rep (default-to u0 (map-get? member-reputation (get proposer proposal))))
                        )
                        (map-set member-reputation (get proposer proposal) (+ proposer-rep u20))
                    )
                )
                true
            )
            (ok approved)
        )
    )
)

;; Create a partnership proposal
(define-public (create-partnership-proposal
    (partner-a principal)
    (partner-b principal)
    (collaboration-type (string-ascii 50))
    (description (string-utf8 500)))
    (let
        (
            (proposer-rep (default-to u0 (map-get? member-reputation tx-sender)))
            (proposal-id (var-get proposal-nonce))
        )
        (asserts! (>= proposer-rep min-reputation-to-propose) err-insufficient-reputation)
        (asserts! (is-some (map-get? artists partner-a)) err-not-found)
        (asserts! (is-some (map-get? artists partner-b)) err-not-found)

        (map-set partnership-proposals proposal-id
            {
                partner-a: partner-a,
                partner-b: partner-b,
                proposer: tx-sender,
                collaboration-type: collaboration-type,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height voting-duration),
                executed: false,
                approved: false
            }
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a partnership proposal
(define-public (vote-on-partnership (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? partnership-proposals proposal-id) err-not-found))
            (voter-rep (default-to u10 (map-get? member-reputation tx-sender)))
            (existing-vote (map-get? partnership-votes {proposal-id: proposal-id, voter: tx-sender}))
        )
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (< stacks-block-height (get end-block proposal)) err-voting-closed)

        ;; Record the vote
        (map-set partnership-votes
            {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, voting-power: voter-rep}
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set partnership-proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-rep)})
            )
            (map-set partnership-proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-rep)})
            )
        )
        (ok true)
    )
)

;; Execute a partnership proposal after voting ends
(define-public (execute-partnership-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? partnership-proposals proposal-id) err-not-found))
        )
        (asserts! (>= stacks-block-height (get end-block proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-invalid-proposal)

        (let
            (
                (approved (> (get votes-for proposal) (get votes-against proposal)))
            )
            ;; Mark proposal as executed
            (map-set partnership-proposals proposal-id
                (merge proposal {executed: true, approved: approved})
            )

            ;; If approved, create the partnership
            (if approved
                (begin
                    (map-set partnerships
                        {partner-a: (get partner-a proposal), partner-b: (get partner-b proposal)}
                        {
                            collaboration-type: (get collaboration-type proposal),
                            created-at: stacks-block-height,
                            active: true
                        }
                    )
                    ;; Award reputation to proposer
                    (let
                        (
                            (proposer-rep (default-to u0 (map-get? member-reputation (get proposer proposal))))
                        )
                        (map-set member-reputation (get proposer proposal) (+ proposer-rep u25))
                    )
                )
                true
            )
            (ok approved)
        )
    )
)

;; Deactivate a partnership
(define-public (deactivate-partnership (partner-a principal) (partner-b principal))
    (let
        (
            (partnership (unwrap! (map-get? partnerships {partner-a: partner-a, partner-b: partner-b}) err-not-found))
        )
        (asserts! (or (is-eq tx-sender partner-a) (is-eq tx-sender partner-b)) err-unauthorized)
        (ok (map-set partnerships
            {partner-a: partner-a, partner-b: partner-b}
            (merge partnership {active: false})
        ))
    )
)

;; read only functions

;; Get artist profile
(define-read-only (get-artist (artist principal))
    (map-get? artists artist)
)

;; Get member reputation
(define-read-only (get-reputation (member principal))
    (ok (default-to u0 (map-get? member-reputation member)))
)

;; Get booking proposal
(define-read-only (get-booking-proposal (proposal-id uint))
    (map-get? booking-proposals proposal-id)
)

;; Get partnership proposal
(define-read-only (get-partnership-proposal (proposal-id uint))
    (map-get? partnership-proposals proposal-id)
)

;; Get partnership status
(define-read-only (get-partnership (partner-a principal) (partner-b principal))
    (map-get? partnerships {partner-a: partner-a, partner-b: partner-b})
)

;; Check if user has voted on a booking proposal
(define-read-only (has-voted-on-booking (proposal-id uint) (voter principal))
    (is-some (map-get? booking-votes {proposal-id: proposal-id, voter: voter}))
)

;; Check if user has voted on a partnership proposal
(define-read-only (has-voted-on-partnership (proposal-id uint) (voter principal))
    (is-some (map-get? partnership-votes {proposal-id: proposal-id, voter: voter}))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)
