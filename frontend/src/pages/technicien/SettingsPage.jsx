import React, { useState, useEffect } from "react";
import {
  Box,
  Paper,
  Typography,
  Switch,
  FormControlLabel,
  Grid,
  List,
  ListItem,
  ListItemText,
  ListItemButton,
  Button,
  Select,
  MenuItem,
  FormControl,
  Alert,
  Tab,
  Tabs,
  Fade,
  Zoom,
  Chip,
  CircularProgress,
  Snackbar,
  ListItemSecondaryAction
} from "@mui/material";

import {
  Settings,
  Security,
  Notifications,
  Backup,
  Info,
  Save,
  DarkMode,
  LightMode,
  ArrowForwardIos
} from "@mui/icons-material";

const SETTINGS_TABS = [
  { label: "Général", icon: <Settings />, key: "general" },
  { label: "Sécurité", icon: <Security />, key: "security" },
  { label: "Notifications", icon: <Notifications />, key: "notifications" },
  { label: "Données", icon: <Backup />, key: "data" },
  { label: "À propos", icon: <Info />, key: "about" }
];

const DEFAULT_SETTINGS = {
  theme: "light",
  language: "fr",
  notifications: true,
  emailNotifications: true,
  soundAlerts: true,
  autoSave: true
};

export default function SettingsTechnicien() {
  const [tabValue, setTabValue] = useState("general");

  const [settings, setSettings] = useState(DEFAULT_SETTINGS);

  const [saving, setSaving] = useState(false);
  const [hasChanges, setHasChanges] = useState(false);
  const [isInitialized, setIsInitialized] = useState(false);

  const [snackbar, setSnackbar] = useState({
    open: false,
    message: "",
    severity: "success"
  });

  // Afficher une notification
  const showSnackbar = (message, severity = "success") => {
    setSnackbar({
      open: true,
      message,
      severity
    });
  };

  // Chargement des paramètres depuis localStorage
  useEffect(() => {
    try {
      const saved = localStorage.getItem("technicienSettings");

      if (saved) {
        const parsedSettings = JSON.parse(saved);

        setSettings({
          ...DEFAULT_SETTINGS,
          ...parsedSettings
        });
      }
    } catch (error) {
      console.error("Erreur lors du chargement des paramètres :", error);
      showSnackbar("Impossible de charger les paramètres", "error");
    } finally {
      setIsInitialized(true);
    }
  }, []);

  // Détecter les modifications après le chargement initial
  useEffect(() => {
    if (!isInitialized) return;

    const saved = localStorage.getItem("technicienSettings");

    if (saved) {
      try {
        const parsedSettings = {
          ...DEFAULT_SETTINGS,
          ...JSON.parse(saved)
        };

        setHasChanges(
          JSON.stringify(settings) !== JSON.stringify(parsedSettings)
        );
      } catch (error) {
        setHasChanges(true);
      }
    } else {
      setHasChanges(
        JSON.stringify(settings) !== JSON.stringify(DEFAULT_SETTINGS)
      );
    }
  }, [settings, isInitialized]);

  // Modifier un paramètre booléen
  const handleToggle = (key) => {
    setSettings((prev) => ({
      ...prev,
      [key]: !prev[key]
    }));
  };

  // Modifier la langue
  const handleLanguageChange = (newLanguage) => {
    setSettings((prev) => ({
      ...prev,
      language: newLanguage
    }));
  };

  // Modifier le thème
  const handleThemeChange = (newTheme) => {
    setSettings((prev) => ({
      ...prev,
      theme: newTheme
    }));

    showSnackbar("Thème appliqué !", "success");
  };

  // Sauvegarder tous les paramètres
  const handleSaveAll = async () => {
    setSaving(true);

    try {
      localStorage.setItem(
        "technicienSettings",
        JSON.stringify(settings)
      );

      setHasChanges(false);

      showSnackbar("Paramètres sauvegardés !", "success");
    } catch (error) {
      console.error("Erreur sauvegarde :", error);

      showSnackbar("Erreur lors de la sauvegarde", "error");
    } finally {
      setSaving(false);
    }
  };

  // Changement d'onglet
  const handleTabChange = (event, newValue) => {
    setTabValue(newValue);
  };

  // Accès à la section sécurité
  const handleSecurityClick = () => {
    showSnackbar("Page Sécurité...", "info");
  };

  // Fermeture du Snackbar
  const handleCloseSnackbar = () => {
    setSnackbar((prev) => ({
      ...prev,
      open: false
    }));
  };

  return (
    <Box
      sx={{
        p: { xs: 2, md: 4 },
        maxWidth: 1000,
        mx: "auto"
      }}
    >

      {/* HEADER */}
      <Fade in timeout={600}>
        <Paper
          sx={{
            p: { xs: 3, md: 4 },
            mb: 4,
            borderRadius: 3,
            boxShadow: 3
          }}
        >
          <Box
            sx={{
              display: "flex",
              alignItems: "center",
              mb: 2
            }}
          >
            <Settings
              color="primary"
              sx={{ mr: 2, fontSize: 32 }}
            />

            <Box>
              <Typography variant="h3">
                Paramètres
              </Typography>

              <Typography color="text.secondary">
                Personnalisez votre expérience
              </Typography>
            </Box>
          </Box>

          <Chip
            label={
              hasChanges
                ? "Modifications non sauvegardées"
                : "À jour"
            }
            color={hasChanges ? "warning" : "success"}
            size="small"
          />
        </Paper>
      </Fade>

      {/* TABS + CONTENU */}
      <Paper
        sx={{
          borderRadius: 3,
          overflow: "hidden",
          boxShadow: 2
        }}
      >
        <Tabs
          value={tabValue}
          onChange={handleTabChange}
          variant="scrollable"
          scrollButtons="auto"
          sx={{ backgroundColor: "grey.50" }}
        >
          {SETTINGS_TABS.map((tab) => (
            <Tab
              key={tab.key}
              value={tab.key}
              icon={tab.icon}
              label={tab.label}
            />
          ))}
        </Tabs>

        {/* GÉNÉRAL */}
        {tabValue === "general" && (
          <Fade in>
            <Box sx={{ p: 4 }}>
              <Typography
                variant="h5"
                gutterBottom
                sx={{ mb: 4 }}
              >
                Apparence & Comportement
              </Typography>

              <Grid container spacing={3}>

                <Grid item xs={12} md={6}>
                  <Paper sx={{ p: 3 }}>
                    <Typography variant="h6" gutterBottom>
                      Thème
                    </Typography>

                    <Box
                      sx={{
                        display: "flex",
                        gap: 2,
                        mt: 2
                      }}
                    >
                      <Chip
                        icon={<LightMode />}
                        label="Clair"
                        onClick={() => handleThemeChange("light")}
                        color={
                          settings.theme === "light"
                            ? "primary"
                            : "default"
                        }
                        clickable
                      />

                      <Chip
                        icon={<DarkMode />}
                        label="Sombre"
                        onClick={() => handleThemeChange("dark")}
                        color={
                          settings.theme === "dark"
                            ? "primary"
                            : "default"
                        }
                        clickable
                      />
                    </Box>
                  </Paper>
                </Grid>

                <Grid item xs={12} md={6}>
                  <Paper sx={{ p: 3 }}>
                    <Typography variant="h6" gutterBottom>
                      Langue
                    </Typography>

                    <FormControl fullWidth size="small">
                      <Select
                        value={settings.language}
                        onChange={(e) =>
                          handleLanguageChange(e.target.value)
                        }
                      >
                        <MenuItem value="fr">
                          Français
                        </MenuItem>

                        <MenuItem value="en">
                          English
                        </MenuItem>

                        <MenuItem value="ar">
                          العربية
                        </MenuItem>
                      </Select>
                    </FormControl>
                  </Paper>
                </Grid>

                <Grid item xs={12}>
                  <Paper sx={{ p: 3 }}>
                    <Typography variant="h6" gutterBottom>
                      Préférences
                    </Typography>

                    <List dense>
                      <ListItem>
                        <ListItemText
                          primary="Sauvegarde automatique"
                        />

                        <Switch
                          checked={settings.autoSave}
                          onChange={() => handleToggle("autoSave")}
                        />
                      </ListItem>
                    </List>
                  </Paper>
                </Grid>

              </Grid>
            </Box>
          </Fade>
        )}

        {/* SÉCURITÉ */}
        {tabValue === "security" && (
          <Fade in>
            <Box sx={{ p: 4 }}>
              <Alert severity="info" sx={{ mb: 3 }}>
                🔐 Gestion complète de la sécurité
              </Alert>

              <ListItemButton
                onClick={handleSecurityClick}
                sx={{
                  p: 3,
                  borderRadius: 2,
                  border: "2px dashed",
                  borderColor: "primary.main"
                }}
              >
                <Security
                  sx={{
                    mr: 2,
                    color: "primary.main",
                    fontSize: 28
                  }}
                />

                <ListItemText
                  primary="Page Sécurité dédiée"
                  secondary="Mot de passe • 2FA • Sessions actives"
                />

                <ListItemSecondaryAction>
                  <ArrowForwardIos />
                </ListItemSecondaryAction>
              </ListItemButton>
            </Box>
          </Fade>
        )}

        {/* NOTIFICATIONS */}
        {tabValue === "notifications" && (
          <Fade in>
            <Box sx={{ p: 4 }}>
              <Typography
                variant="h5"
                gutterBottom
                sx={{ mb: 4 }}
              >
                Notifications
              </Typography>

              <Grid container spacing={2}>

                <Grid item xs={12} md={4}>
                  <FormControlLabel
                    control={
                      <Switch
                        checked={settings.notifications}
                        onChange={() => handleToggle("notifications")}
                      />
                    }
                    label="Système"
                  />
                </Grid>

                <Grid item xs={12} md={4}>
                  <FormControlLabel
                    control={
                      <Switch
                        checked={settings.emailNotifications}
                        onChange={() =>
                          handleToggle("emailNotifications")
                        }
                      />
                    }
                    label="Email"
                  />
                </Grid>

                <Grid item xs={12} md={4}>
                  <FormControlLabel
                    control={
                      <Switch
                        checked={settings.soundAlerts}
                        onChange={() => handleToggle("soundAlerts")}
                      />
                    }
                    label="Sons"
                  />
                </Grid>

              </Grid>
            </Box>
          </Fade>
        )}

        {/* DONNÉES */}
        {tabValue === "data" && (
          <Fade in>
            <Box sx={{ p: 4 }}>
              <List>
                <ListItemButton>
                  <ListItemText primary="Exporter données" />
                </ListItemButton>

                <ListItemButton>
                  <ListItemText primary="Télécharger rapports" />
                </ListItemButton>

                <ListItem sx={{ color: "error.main" }}>
                  <ListItemText primary="Supprimer compte" />
                </ListItem>
              </List>
            </Box>
          </Fade>
        )}

        {/* À PROPOS */}
        {tabValue === "about" && (
          <Fade in>
            <Box sx={{ p: 4 }}>
              <List>
                <ListItem>
                  <ListItemText
                    primary="Version"
                    secondary="2.1.3 (Mars 2026)"
                  />
                </ListItem>

                <ListItemButton>
                  <ListItemText primary="Logs système" />
                </ListItemButton>

                <ListItemButton>
                  <ListItemText primary="Support" />
                </ListItemButton>
              </List>
            </Box>
          </Fade>
        )}

      </Paper>

      {/* BOUTON SAUVEGARDE */}
      <Zoom in={hasChanges}>
        <Box
          sx={{
            mt: 4,
            textAlign: "right"
          }}
        >
          <Button
            variant="contained"
            onClick={handleSaveAll}
            startIcon={
              saving
                ? <CircularProgress size={20} />
                : <Save />
            }
            disabled={!hasChanges || saving}
            size="large"
          >
            {saving
              ? "Sauvegarde..."
              : "Sauvegarder tout"}
          </Button>
        </Box>
      </Zoom>

      {/* SNACKBAR */}
      <Snackbar
        open={snackbar.open}
        autoHideDuration={4000}
        onClose={handleCloseSnackbar}
      >
        <Alert
          severity={snackbar.severity}
          onClose={handleCloseSnackbar}
        >
          {snackbar.message}
        </Alert>
      </Snackbar>

    </Box>
  );
}