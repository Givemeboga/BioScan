import React, { useCallback, useEffect, useState } from "react";
import {
  Alert,
  Box,
  Button,
  Chip,
  CircularProgress,
  Paper,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Typography,
} from "@mui/material";
import HistoryIcon from "@mui/icons-material/History";
import RefreshIcon from "@mui/icons-material/Refresh";
import { getAllBilans } from "../../services/Technicien/bilanService";

const getStatusColor = (status) => {
  switch ((status || "").toUpperCase()) {
    case "VALIDE":
    case "TERMINE":
    case "TERMINÉ":
      return "success";
    case "EN_COURS":
    case "EN COURS":
      return "primary";
    case "REJETE":
    case "ERREUR":
      return "error";
    default:
      return "default";
  }
};

export default function TechnicienHistory() {
  const [bilans, setBilans] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  const loadHistory = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const result = await getAllBilans();
      setBilans(Array.isArray(result) ? result : []);
    } catch (loadError) {
      setError(loadError.message || "Impossible de charger l’historique.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadHistory();
  }, [loadHistory]);

  const sortedBilans = [...bilans].sort((a, b) => {
    const dateA = a.date_generation ? new Date(a.date_generation).getTime() : 0;
    const dateB = b.date_generation ? new Date(b.date_generation).getTime() : 0;
    return dateB - dateA;
  });

  return (
    <Box sx={{ p: { xs: 2, md: 4 }, maxWidth: 1400, mx: "auto" }}>
      <Stack
        direction={{ xs: "column", sm: "row" }}
        justifyContent="space-between"
        alignItems={{ xs: "stretch", sm: "center" }}
        spacing={2}
        sx={{ mb: 3 }}
      >
        <Box>
          <Stack direction="row" spacing={1} alignItems="center">
            <HistoryIcon color="primary" />
            <Typography variant="h4" component="h1" fontWeight={700}>
              Historique
            </Typography>
          </Stack>
          <Typography color="text.secondary" sx={{ mt: 0.5 }}>
            Consultez les bilans associés à votre compte technicien.
          </Typography>
        </Box>
        <Button
          variant="outlined"
          startIcon={<RefreshIcon />}
          onClick={loadHistory}
          disabled={loading}
        >
          Actualiser
        </Button>
      </Stack>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} action={
          <Button color="inherit" size="small" onClick={loadHistory}>
            Réessayer
          </Button>
        }>
          {error}
        </Alert>
      )}

      <TableContainer component={Paper} sx={{ borderRadius: 2 }}>
        <Table>
          <TableHead>
            <TableRow>
              <TableCell>ID</TableCell>
              <TableCell>Fichier</TableCell>
              <TableCell>Type</TableCell>
              <TableCell>Statut</TableCell>
              <TableCell>Date</TableCell>
            </TableRow>
          </TableHead>
          <TableBody>
            {loading ? (
              <TableRow>
                <TableCell colSpan={5} align="center" sx={{ py: 5 }}>
                  <CircularProgress size={28} aria-label="Chargement de l’historique" />
                </TableCell>
              </TableRow>
            ) : sortedBilans.length ? (
              sortedBilans.map((bilan) => (
                <TableRow key={bilan.bilan_id} hover>
                  <TableCell>{bilan.bilan_id ?? "—"}</TableCell>
                  <TableCell>{bilan.nom_fichier || `Bilan ${bilan.bilan_id ?? ""}`}</TableCell>
                  <TableCell>{bilan.type || "—"}</TableCell>
                  <TableCell>
                    <Chip
                      size="small"
                      label={bilan.statut || "BROUILLON"}
                      color={getStatusColor(bilan.statut)}
                    />
                  </TableCell>
                  <TableCell>
                    {bilan.date_generation
                      ? new Date(bilan.date_generation).toLocaleString("fr-FR")
                      : "Date indisponible"}
                  </TableCell>
                </TableRow>
              ))
            ) : (
              <TableRow>
                <TableCell colSpan={5} align="center" sx={{ py: 5, color: "text.secondary" }}>
                  Aucun bilan dans l’historique.
                </TableCell>
              </TableRow>
            )}
          </TableBody>
        </Table>
      </TableContainer>
    </Box>
  );
}
