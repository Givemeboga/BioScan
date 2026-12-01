import React, { useState } from "react";
import {
  Alert,
  Box,
  Button,
  CircularProgress,
  Paper,
  Stack,
  TextField,
  Typography,
} from "@mui/material";
import SecurityIcon from "@mui/icons-material/Security";
import { changeTechnicienPassword } from "../../services/Technicien/authService";

export default function TechnicienSecurity() {
  const [form, setForm] = useState({
    ancienPassword: "",
    nouveauPassword: "",
    confirmation: "",
  });
  const [submitting, setSubmitting] = useState(false);
  const [feedback, setFeedback] = useState(null);

  const updateField = (field) => (event) => {
    setForm((current) => ({ ...current, [field]: event.target.value }));
    setFeedback(null);
  };

  const handleSubmit = async (event) => {
    event.preventDefault();
    if (form.nouveauPassword.length < 8) {
      setFeedback({ severity: "error", message: "Le nouveau mot de passe doit contenir au moins 8 caractères." });
      return;
    }
    if (form.nouveauPassword !== form.confirmation) {
      setFeedback({ severity: "error", message: "La confirmation ne correspond pas au nouveau mot de passe." });
      return;
    }

    setSubmitting(true);
    setFeedback(null);
    try {
      const result = await changeTechnicienPassword(form.ancienPassword, form.nouveauPassword);
      setForm({ ancienPassword: "", nouveauPassword: "", confirmation: "" });
      setFeedback({ severity: "success", message: result.message || "Mot de passe modifié avec succès." });
    } catch (error) {
      setFeedback({ severity: "error", message: error.message || "Échec de la modification du mot de passe." });
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <Box sx={{ p: { xs: 2, md: 4 }, maxWidth: 900, mx: "auto" }}>
      <Stack direction="row" spacing={1} alignItems="center" sx={{ mb: 1 }}>
        <SecurityIcon color="primary" />
        <Typography variant="h4" component="h1" fontWeight={700}>
          Sécurité
        </Typography>
      </Stack>
      <Typography color="text.secondary" sx={{ mb: 3 }}>
        Modifiez le mot de passe associé à votre compte technicien.
      </Typography>

      <Paper component="form" onSubmit={handleSubmit} sx={{ p: { xs: 2, sm: 4 }, borderRadius: 2 }}>
        <Stack spacing={2.5}>
          {feedback && <Alert severity={feedback.severity}>{feedback.message}</Alert>}
          <TextField
            label="Mot de passe actuel"
            type="password"
            autoComplete="current-password"
            value={form.ancienPassword}
            onChange={updateField("ancienPassword")}
            required
            fullWidth
          />
          <TextField
            label="Nouveau mot de passe"
            type="password"
            autoComplete="new-password"
            value={form.nouveauPassword}
            onChange={updateField("nouveauPassword")}
            inputProps={{ minLength: 8 }}
            helperText="8 caractères minimum"
            required
            fullWidth
          />
          <TextField
            label="Confirmer le nouveau mot de passe"
            type="password"
            autoComplete="new-password"
            value={form.confirmation}
            onChange={updateField("confirmation")}
            required
            fullWidth
          />
          <Box>
            <Button
              type="submit"
              variant="contained"
              disabled={submitting}
              startIcon={submitting ? <CircularProgress size={18} color="inherit" /> : <SecurityIcon />}
            >
              {submitting ? "Modification..." : "Modifier le mot de passe"}
            </Button>
          </Box>
        </Stack>
      </Paper>
    </Box>
  );
}
