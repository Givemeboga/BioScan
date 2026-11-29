
/* =========================================================
   BIOSCAN - SCHEMA COMPLET DE LA BASE DE DONNEES
========================================================= */


/* =========================================================
   1. ENUMS
========================================================= */

CREATE TYPE statut_user AS ENUM (
    'ACTIVE',
    'INACTIVE'
);

CREATE TYPE statut_document AS ENUM (
    'BROUILLON',
    'EN_COURS',
    'VALIDE',
    'REJETE',
    'ARCHIVE'
);

CREATE TYPE statut_notification AS ENUM (
    'UNREAD',
    'READ'
);

CREATE TYPE statut_otp AS ENUM (
    'EXPIRE',
    'UTILISE',
    'ACTIF'
);


/* =========================================================
   2. ROLES
========================================================= */

CREATE TABLE role (
    role_id BIGSERIAL PRIMARY KEY,
    nom VARCHAR(50) UNIQUE NOT NULL,
    description TEXT
);

INSERT INTO role (nom, description) VALUES
('Administrateur', 'Accès complet au système'),
('Patient', 'Utilisateur patient'),
('Technicien biologiste', 'Responsable des analyses biologiques'),
('Medecin', 'Médecin consultant');


/* =========================================================
   3. UTILISATEUR
========================================================= */

CREATE TABLE utilisateur (
    utilisateur_id BIGSERIAL PRIMARY KEY,
    nom_utilisateur VARCHAR(100),
    email VARCHAR(255) UNIQUE,
    mot_de_passe TEXT,
    telephone VARCHAR(30),
    adresse TEXT,
    date_naissance DATE,
    statut statut_user,
    role_id BIGINT REFERENCES role(role_id),
    date_generation TIMESTAMP DEFAULT NOW(),
    date_mise_a_jour TIMESTAMP DEFAULT NOW()
);


/* =========================================================
   4. SPECIALISATIONS UTILISATEUR
========================================================= */

CREATE TABLE medecin_biologiste (
    medecin_id BIGSERIAL PRIMARY KEY,
    utilisateur_id BIGINT UNIQUE
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE CASCADE
);

CREATE TABLE administrateur (
    administrateur_id BIGSERIAL PRIMARY KEY,
    utilisateur_id BIGINT UNIQUE
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE CASCADE
);

CREATE TABLE technicien_biologiste (
    technicien_id BIGSERIAL PRIMARY KEY,
    utilisateur_id BIGINT UNIQUE
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE CASCADE
);

CREATE TABLE patient (
    patient_id BIGSERIAL PRIMARY KEY,
    utilisateur_id BIGINT UNIQUE
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE CASCADE
);


/* =========================================================
   5. PREFERENCES PATIENT
========================================================= */

CREATE TABLE patient_preferences (
    patient_id BIGINT PRIMARY KEY
        REFERENCES patient(patient_id)
        ON DELETE CASCADE,
    notifications BOOLEAN NOT NULL DEFAULT TRUE,
    newsletter BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMP DEFAULT NOW()
);


/* =========================================================
   6. BILAN BIOLOGIQUE
========================================================= */

CREATE TABLE bilan_biologique (
    bilan_id BIGSERIAL PRIMARY KEY,
    statut statut_document,
    type VARCHAR(100),
    nom_fichier TEXT,
    date_generation TIMESTAMP DEFAULT NOW(),

    patient_id BIGINT
        REFERENCES patient(patient_id),

    technicien_id BIGINT
        REFERENCES technicien_biologiste(technicien_id),

    medecin_id BIGINT
        REFERENCES medecin_biologiste(medecin_id)
        ON DELETE SET NULL
);


/* =========================================================
   7. RAPPORT MEDICAL
========================================================= */

CREATE TABLE rapport_medical (
    rapport_medical_id BIGSERIAL PRIMARY KEY,
    statut statut_document,
    date_generation TIMESTAMP DEFAULT NOW(),
    date_validation TIMESTAMP,

    bilan_id BIGINT
        REFERENCES bilan_biologique(bilan_id),

    patient_id BIGINT
        REFERENCES patient(patient_id),

    medecin_id BIGINT
        REFERENCES medecin_biologiste(medecin_id)
);


/* =========================================================
   8. RAPPORT ANOMALIE
========================================================= */

CREATE TABLE rapport_anomalie (
    rapport_anomalie_id BIGSERIAL PRIMARY KEY,
    version VARCHAR(50),
    statut statut_document,
    type_anomalie VARCHAR(100),
    date_generation TIMESTAMP DEFAULT NOW(),

    patient_id BIGINT
        REFERENCES patient(patient_id),

    medecin_id BIGINT
        REFERENCES medecin_biologiste(medecin_id),

    bilan_id BIGINT
        REFERENCES bilan_biologique(bilan_id)
        ON DELETE CASCADE
);


/* =========================================================
   9. VALIDATION ANOMALIE
========================================================= */

CREATE TABLE validation_anomalie (
    validation_anomalie_id BIGSERIAL PRIMARY KEY,
    decision VARCHAR(50),
    commentaire TEXT,
    date_validation TIMESTAMP DEFAULT NOW(),

    rapport_anomalie_id BIGINT
        REFERENCES rapport_anomalie(rapport_anomalie_id),

    medecin_id BIGINT
        REFERENCES medecin_biologiste(medecin_id)
);


/* =========================================================
   10. ANALYSEUR IA
========================================================= */

CREATE TABLE analyseur_ia (
    analyseur_id BIGSERIAL PRIMARY KEY,
    nom_analyseur VARCHAR(100),
    version VARCHAR(50),
    type VARCHAR(100),
    description TEXT
);


/* =========================================================
   11. LIENS ANALYSEUR - BILANS ET RAPPORTS
========================================================= */

CREATE TABLE analyse_bilan (
    analyseur_id BIGINT
        REFERENCES analyseur_ia(analyseur_id),

    bilan_id BIGINT
        REFERENCES bilan_biologique(bilan_id),

    PRIMARY KEY (analyseur_id, bilan_id)
);

CREATE TABLE analyse_rapport_medical (
    analyseur_id BIGINT
        REFERENCES analyseur_ia(analyseur_id),

    rapport_medical_id BIGINT
        REFERENCES rapport_medical(rapport_medical_id),

    PRIMARY KEY (analyseur_id, rapport_medical_id)
);

CREATE TABLE analyse_rapport_anomalie (
    analyseur_id BIGINT
        REFERENCES analyseur_ia(analyseur_id),

    rapport_anomalie_id BIGINT
        REFERENCES rapport_anomalie(rapport_anomalie_id),

    PRIMARY KEY (analyseur_id, rapport_anomalie_id)
);


/* =========================================================
   12. PERMISSIONS
========================================================= */

CREATE TABLE permissions (
    permission_id BIGSERIAL PRIMARY KEY,
    nom_permission VARCHAR(100) UNIQUE,
    description TEXT
);

CREATE TABLE role_permissions (
    role_id BIGINT
        REFERENCES role(role_id)
        ON DELETE CASCADE,

    permission_id BIGINT
        REFERENCES permissions(permission_id)
        ON DELETE CASCADE,

    PRIMARY KEY (role_id, permission_id)
);


/* =========================================================
   13. OTP
========================================================= */

CREATE TABLE code_otp (
    otp_id BIGSERIAL PRIMARY KEY,
    code_generer VARCHAR(10),
    raison VARCHAR(100),
    statut statut_otp,
    expiration TIMESTAMP,
    date_generation TIMESTAMP DEFAULT NOW(),

    utilisateur_id BIGINT
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE CASCADE
);


/* =========================================================
   14. JOURNAL AUDIT
========================================================= */

CREATE TABLE journal_audit (
    journal_id BIGSERIAL PRIMARY KEY,
    type_action VARCHAR(100),
    details JSON,
    date_generation TIMESTAMP DEFAULT NOW(),
    agent_utilisateur VARCHAR(255),

    utilisateur_id BIGINT
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE SET NULL
);


/* =========================================================
   15. EVENEMENTS DE SECURITE
========================================================= */

CREATE TABLE evenement_securite (
    evenement_id BIGSERIAL PRIMARY KEY,
    type_evenement VARCHAR(100),
    ip VARCHAR(50),
    status VARCHAR(50),
    agent_utilisateur VARCHAR(255),

    utilisateur_id BIGINT
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE SET NULL
);


/* =========================================================
   16. NOTIFICATIONS
========================================================= */

CREATE TABLE notifications (
    notification_id BIGSERIAL PRIMARY KEY,
    description TEXT,
    titre VARCHAR(255),
    statut statut_notification,
    date_generation TIMESTAMP DEFAULT NOW(),
    date_mise_a_jour TIMESTAMP DEFAULT NOW(),

    utilisateur_id BIGINT
        REFERENCES utilisateur(utilisateur_id)
        ON DELETE CASCADE
);


/* =========================================================
   17. DONNEES DE TEST - UTILISATEURS
========================================================= */

INSERT INTO utilisateur (
    utilisateur_id,
    nom_utilisateur,
    email,
    mot_de_passe,
    telephone,
    adresse,
    date_naissance,
    statut,
    role_id,
    date_generation,
    date_mise_a_jour
)
VALUES
(
    1, 'Alice Dupont', 'alice.dupont@email.com',
    'pass123', '12345678', '10 rue A, Paris',
    '1990-03-15', 'ACTIVE',
    (SELECT role_id FROM role WHERE nom = 'Patient'),
    NOW(), NOW()
),
(
    2, 'Bob Martin', 'bob.martin@email.com',
    'pass456', '87654321', '25 rue B, Lyon',
    '1985-07-22', 'ACTIVE',
    (SELECT role_id FROM role WHERE nom = 'Patient'),
    NOW(), NOW()
),
(
    3, 'Charlie Bernard', 'charlie.bernard@email.com',
    'pass789', '11223344', '5 rue C, Marseille',
    '2000-01-30', 'INACTIVE',
    (SELECT role_id FROM role WHERE nom = 'Patient'),
    NOW(), NOW()
),
(
    4, 'Medecin Test', 'medecin@email.com',
    'passmed', '22334455', 'Monastir, Tunisie',
    '1980-05-10', 'ACTIVE',
    (SELECT role_id FROM role WHERE nom = 'Medecin'),
    NOW(), NOW()
),
(
    5, 'Technicien Test', 'technicien@email.com',
    'passtech', '33445566', 'Monastir, Tunisie',
    '1995-08-20', 'ACTIVE',
    (SELECT role_id FROM role WHERE nom = 'Technicien biologiste'),
    NOW(), NOW()
),
(
    6, 'Admin Test', 'admin@email.com',
    'passadmin', '44556677', 'Monastir, Tunisie',
    '1992-12-01', 'ACTIVE',
    (SELECT role_id FROM role WHERE nom = 'Administrateur'),
    NOW(), NOW()
);


/* =========================================================
   18. DONNEES DE TEST - SPECIALISATIONS
========================================================= */

INSERT INTO patient (patient_id, utilisateur_id) VALUES
(1, 1),
(2, 2),
(3, 3);

INSERT INTO medecin_biologiste (medecin_id, utilisateur_id)
VALUES (1, 4);

INSERT INTO technicien_biologiste (technicien_id, utilisateur_id)
VALUES (1, 5);

INSERT INTO administrateur (administrateur_id, utilisateur_id)
VALUES (1, 6);


/* =========================================================
   19. PREFERENCES PAR DEFAUT DES PATIENTS
========================================================= */

INSERT INTO patient_preferences (
    patient_id,
    notifications,
    newsletter
)
SELECT patient_id, TRUE, FALSE
FROM patient
ON CONFLICT (patient_id) DO NOTHING;


/* =========================================================
   20. DONNEES DE TEST - BILANS BIOLOGIQUES
========================================================= */

INSERT INTO bilan_biologique (
    bilan_id,
    type,
    statut,
    date_generation,
    nom_fichier,
    patient_id,
    technicien_id,
    medecin_id
)
VALUES
(
    1, 'Sang', 'BROUILLON',
    NOW(), 'bilan_sang_001.pdf', 1, 1, 1
),
(
    2, 'Urine', 'EN_COURS',
    NOW(), 'bilan_urine_002.xlsx', 2, 1, 1
),
(
    3, 'Cholestérol', 'VALIDE',
    NOW(), 'bilan_chol_003.pdf', 3, 1, 1
);


/* =========================================================
   21. DONNEES DE TEST - NOTIFICATIONS
========================================================= */

INSERT INTO notifications (
    titre,
    description,
    statut,
    date_generation,
    date_mise_a_jour,
    utilisateur_id
)
VALUES
(
    'Analyse terminée',
    'Le bilan sanguin du patient #1 est terminé.',
    'UNREAD', NOW(), NOW(), 6
),
(
    'Nouveau bilan',
    'Un nouveau fichier a été uploadé.',
    'UNREAD', NOW(), NOW(), 6
),
(
    'Validation médecin',
    'Le médecin a validé le rapport médical.',
    'READ', NOW(), NOW(), 6
),
(
    'Erreur fichier',
    'Le fichier CSV contient des colonnes manquantes.',
    'UNREAD', NOW(), NOW(), 6
),
(
    'Rapport généré',
    'Le rapport anomalie est disponible.',
    'READ', NOW(), NOW(), 6
);


/* =========================================================
   22. SYNCHRONISATION DES SEQUENCES
========================================================= */

SELECT setval(
    pg_get_serial_sequence('role', 'role_id'),
    (SELECT MAX(role_id) FROM role),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('utilisateur', 'utilisateur_id'),
    (SELECT MAX(utilisateur_id) FROM utilisateur),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('patient', 'patient_id'),
    (SELECT MAX(patient_id) FROM patient),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('medecin_biologiste', 'medecin_id'),
    (SELECT MAX(medecin_id) FROM medecin_biologiste),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('technicien_biologiste', 'technicien_id'),
    (SELECT MAX(technicien_id) FROM technicien_biologiste),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('administrateur', 'administrateur_id'),
    (SELECT MAX(administrateur_id) FROM administrateur),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('bilan_biologique', 'bilan_id'),
    (SELECT MAX(bilan_id) FROM bilan_biologique),
    TRUE
);

SELECT setval(
    pg_get_serial_sequence('notifications', 'notification_id'),
    (SELECT MAX(notification_id) FROM notifications),
    TRUE
);


/* =========================================================
   FIN DU SCHEMA BIOSCAN
========================================================= */
