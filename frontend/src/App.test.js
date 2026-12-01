import { render } from '@testing-library/react';
import { TextDecoder, TextEncoder } from 'util';

global.TextEncoder = TextEncoder;
global.TextDecoder = TextDecoder;

const App = require('./App').default;

test('renders the application without crashing', () => {
  render(<App />);
});
