
import { render, screen } from '@testing-library/react';
import App from './App';

test('affiche correctement la page d’accueil BioScan', () => {
  render(<App />);

  expect(
    screen.getByRole('heading', {
      name: /vos résultats d'analyses/i,
    })
  ).toBeInTheDocument();

  expect(
    screen.getByRole('link', { name: /se connecter/i })
  ).toBeInTheDocument();

  expect(
    screen.getByRole('link', { name: /s'inscrire/i })
  ).toBeInTheDocument();
});
