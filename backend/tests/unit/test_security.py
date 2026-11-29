"""Tests unitaires de utils.security : mots de passe et jetons JWT."""
from datetime import timedelta

import pytest
from fastapi import HTTPException
from jose import jwt

from utils import security
from utils.security import (
    ALGORITHM,
    SECRET_KEY,
    create_access_token,
    hash_password,
    verify_access_token,
    verify_password,
)


def test_mot_de_passe_est_hache_et_verifiable():
    hashed = hash_password("Secret123!")
    assert hashed != "Secret123!"
    assert verify_password("Secret123!", hashed)


def test_mauvais_mot_de_passe_est_refuse():
    assert not verify_password("autre", hash_password("Secret123!"))


def test_deux_hachages_du_meme_mot_de_passe_different():
    assert hash_password("Secret123!") != hash_password("Secret123!")


def test_jeton_contient_sub_role_et_expiration():
    token = create_access_token({"sub": "7", "role": "Patient"})
    payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
    assert payload["sub"] == "7"
    assert payload["role"] == "Patient"
    assert "exp" in payload


def test_verify_access_token_retourne_identite():
    token = create_access_token({"sub": "12", "role": "Medecin"})
    assert verify_access_token(token) == {
        "user_id": 12,
        "utilisateur_id": 12,
        "role": "Medecin",
    }


def test_jeton_expire_est_refuse():
    token = create_access_token({"sub": "1", "role": "Patient"}, timedelta(seconds=-5))
    with pytest.raises(HTTPException) as exc:
        verify_access_token(token)
    assert exc.value.status_code == 401


def test_jeton_signe_avec_une_autre_cle_est_refuse():
    faux = jwt.encode({"sub": "1", "role": "Administrateur"}, "mauvaise-cle", algorithm=ALGORITHM)
    with pytest.raises(HTTPException) as exc:
        verify_access_token(faux)
    assert exc.value.status_code == 401


def test_jeton_sans_sub_est_refuse():
    token = jwt.encode({"role": "Patient"}, security.SECRET_KEY, algorithm=ALGORITHM)
    with pytest.raises(HTTPException) as exc:
        verify_access_token(token)
    assert exc.value.status_code == 401


def test_texte_quelconque_nest_pas_un_jeton():
    with pytest.raises(HTTPException) as exc:
        verify_access_token("ceci-n-est-pas-un-jwt")
    assert exc.value.status_code == 401
