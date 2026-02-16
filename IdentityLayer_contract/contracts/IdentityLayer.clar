;; title: IdentityLayer
;; version: 1.0.0
;; summary: Decentralized identity and privacy-preserving smart contract
;; description: A comprehensive identity management system that allows users to create
;;              decentralized identities, manage verifiable credentials, and control
;;              privacy settings with selective disclosure capabilities

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-IDENTITY-EXISTS (err u101))
(define-constant ERR-IDENTITY-NOT-FOUND (err u102))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VERIFIED (err u104))
(define-constant ERR-NOT-VERIFIER (err u105))
(define-constant ERR-CREDENTIAL-REVOKED (err u106))
(define-constant ERR-INVALID-PERMISSION (err u107))

;; data vars
;;
(define-data-var identity-count uint u0)
(define-data-var credential-count uint u0)

;; data maps
;;

;; Identity registry - maps principal to identity metadata
(define-map identities
    principal
    {
        did: (string-ascii 128),
        created-at: uint,
        updated-at: uint,
        is-active: bool,
        metadata-hash: (string-ascii 64)
    }
)

;; Credentials - maps credential-id to credential data
(define-map credentials
    uint
    {
        owner: principal,
        issuer: principal,
        credential-type: (string-ascii 64),
        credential-hash: (string-ascii 64),
        issued-at: uint,
        expires-at: (optional uint),
        is-revoked: bool,
        revoked-at: (optional uint)
    }
)

;; Privacy settings - controls who can view identity information
(define-map privacy-settings
    principal
    {
        is-public: bool,
        allow-verifiers: bool
    }
)

;; Access permissions - granular control over who can access what
(define-map access-permissions
    { owner: principal, viewer: principal }
    {
        can-view-identity: bool,
        can-view-credentials: bool,
        granted-at: uint
    }
)

;; Authorized verifiers - trusted entities that can verify credentials
(define-map authorized-verifiers
    principal
    {
        name: (string-ascii 64),
        authorized-at: uint,
        is-active: bool
    }
)

;; Credential ownership index
(define-map user-credentials
    { owner: principal, credential-id: uint }
    bool
)

;; Verification records
(define-map verifications
    { credential-id: uint, verifier: principal }
    {
        verified-at: uint,
        is-valid: bool
    }
)

;; public functions
;;

;; Create a new decentralized identity
(define-public (create-identity (did (string-ascii 128)) (metadata-hash (string-ascii 64)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? identities caller)) ERR-IDENTITY-EXISTS)

        (map-set identities
            caller
            {
                did: did,
                created-at: stacks-block-height,
                updated-at: stacks-block-height,
                is-active: true,
                metadata-hash: metadata-hash
            }
        )

        ;; Set default privacy settings
        (map-set privacy-settings
            caller
            {
                is-public: false,
                allow-verifiers: true
            }
        )

        (var-set identity-count (+ (var-get identity-count) u1))
        (ok true)
    )
)

;; Update identity metadata
(define-public (update-identity (metadata-hash (string-ascii 64)))
    (let
        (
            (caller tx-sender)
            (identity (unwrap! (map-get? identities caller) ERR-IDENTITY-NOT-FOUND))
        )
        (map-set identities
            caller
            (merge identity {
                metadata-hash: metadata-hash,
                updated-at: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Issue a new credential
(define-public (issue-credential
    (recipient principal)
    (credential-type (string-ascii 64))
    (credential-hash (string-ascii 64))
    (expires-at (optional uint)))
    (let
        (
            (credential-id (var-get credential-count))
        )
        ;; Verify recipient has an identity
        (asserts! (is-some (map-get? identities recipient)) ERR-IDENTITY-NOT-FOUND)

        (map-set credentials
            credential-id
            {
                owner: recipient,
                issuer: tx-sender,
                credential-type: credential-type,
                credential-hash: credential-hash,
                issued-at: stacks-block-height,
                expires-at: expires-at,
                is-revoked: false,
                revoked-at: none
            }
        )

        ;; Add to user's credential index
        (map-set user-credentials
            { owner: recipient, credential-id: credential-id }
            true
        )

        (var-set credential-count (+ credential-id u1))
        (ok credential-id)
    )
)

;; Revoke a credential
(define-public (revoke-credential (credential-id uint))
    (let
        (
            (credential (unwrap! (map-get? credentials credential-id) ERR-CREDENTIAL-NOT-FOUND))
        )
        ;; Only issuer or owner can revoke
        (asserts! (or (is-eq tx-sender (get issuer credential))
                     (is-eq tx-sender (get owner credential)))
                 ERR-NOT-AUTHORIZED)

        (map-set credentials
            credential-id
            (merge credential {
                is-revoked: true,
                revoked-at: (some stacks-block-height)
            })
        )
        (ok true)
    )
)

;; Update privacy settings
(define-public (update-privacy-settings (is-public bool) (allow-verifiers bool))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-some (map-get? identities caller)) ERR-IDENTITY-NOT-FOUND)

        (map-set privacy-settings
            caller
            {
                is-public: is-public,
                allow-verifiers: allow-verifiers
            }
        )
        (ok true)
    )
)

;; Grant access permissions to a viewer
(define-public (grant-access
    (viewer principal)
    (view-identity bool)
    (view-credentials bool))
    (begin
        (asserts! (is-some (map-get? identities tx-sender)) ERR-IDENTITY-NOT-FOUND)

        (map-set access-permissions
            { owner: tx-sender, viewer: viewer }
            {
                can-view-identity: view-identity,
                can-view-credentials: view-credentials,
                granted-at: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Revoke access permissions
(define-public (revoke-access (viewer principal))
    (begin
        (map-delete access-permissions { owner: tx-sender, viewer: viewer })
        (ok true)
    )
)

;; Add authorized verifier (contract owner only)
(define-public (add-verifier (verifier principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set authorized-verifiers
            verifier
            {
                name: name,
                authorized-at: stacks-block-height,
                is-active: true
            }
        )
        (ok true)
    )
)

;; Remove authorized verifier (contract owner only)
(define-public (remove-verifier (verifier principal))
    (let
        (
            (verifier-data (unwrap! (map-get? authorized-verifiers verifier) ERR-NOT-VERIFIER))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set authorized-verifiers
            verifier
            (merge verifier-data { is-active: false })
        )
        (ok true)
    )
)

;; Verify a credential (verifiers only)
(define-public (verify-credential (credential-id uint) (is-valid bool))
    (let
        (
            (credential (unwrap! (map-get? credentials credential-id) ERR-CREDENTIAL-NOT-FOUND))
            (verifier-data (unwrap! (map-get? authorized-verifiers tx-sender) ERR-NOT-VERIFIER))
        )
        (asserts! (get is-active verifier-data) ERR-NOT-VERIFIER)
        (asserts! (not (get is-revoked credential)) ERR-CREDENTIAL-REVOKED)

        (map-set verifications
            { credential-id: credential-id, verifier: tx-sender }
            {
                verified-at: stacks-block-height,
                is-valid: is-valid
            }
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get identity information
(define-read-only (get-identity (user principal))
    (ok (map-get? identities user))
)

;; Get credential details
(define-read-only (get-credential (credential-id uint))
    (ok (map-get? credentials credential-id))
)

;; Get privacy settings
(define-read-only (get-privacy-settings (user principal))
    (ok (map-get? privacy-settings user))
)

;; Check if viewer has access to owner's data
(define-read-only (has-access (owner principal) (viewer principal))
    (ok (map-get? access-permissions { owner: owner, viewer: viewer }))
)

;; Check if principal is an authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
    (match (map-get? authorized-verifiers verifier)
        verifier-data (ok (get is-active verifier-data))
        (ok false)
    )
)

;; Get verification status of a credential
(define-read-only (get-verification (credential-id uint) (verifier principal))
    (ok (map-get? verifications { credential-id: credential-id, verifier: verifier }))
)

;; Check if user owns a credential
(define-read-only (owns-credential (owner principal) (credential-id uint))
    (ok (default-to false (map-get? user-credentials { owner: owner, credential-id: credential-id })))
)

;; Get total identity count
(define-read-only (get-identity-count)
    (ok (var-get identity-count))
)

;; Get total credential count
(define-read-only (get-credential-count)
    (ok (var-get credential-count))
)

;; Check if credential is valid (not revoked and not expired)
(define-read-only (is-credential-valid (credential-id uint))
    (match (map-get? credentials credential-id)
        credential
            (ok (and
                (not (get is-revoked credential))
                (match (get expires-at credential)
                    expiry (< stacks-block-height expiry)
                    true
                )
            ))
        (ok false)
    )
)

;; private functions
;;

;; Check if viewer can access owner's identity based on privacy settings and permissions
(define-private (can-view-identity (owner principal) (viewer principal))
    (let
        (
            (privacy (default-to { is-public: false, allow-verifiers: false }
                                (map-get? privacy-settings owner)))
            (permissions (map-get? access-permissions { owner: owner, viewer: viewer }))
            (is-verifier (match (map-get? authorized-verifiers viewer)
                             verifier-data (get is-active verifier-data)
                             false))
        )
        (or
            (get is-public privacy)
            (and (get allow-verifiers privacy) is-verifier)
            (match permissions
                perms (get can-view-identity perms)
                false
            )
        )
    )
)
