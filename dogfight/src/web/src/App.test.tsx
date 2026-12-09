import { render, screen } from '@testing-library/react'
import { expect, it } from 'vitest'
import App from './App'

it('should render the empty app shell when opened (US-0.1)', () => {
  render(<App />)

  expect(
    screen.getByRole('heading', { name: 'Dogfight', level: 1 }),
  ).toBeTruthy()
  expect(screen.getByText(/Game features are not implemented yet/)).toBeTruthy()
})
