import { within } from '@testing-library/react'
import { expect, it } from 'vitest'

it('should mount the app in the root element when bootstrapping [US-0.2]', async () => {
  const root = document.createElement('div')
  root.id = 'root'
  document.body.appendChild(root)

  await import('./main')

  expect(
    await within(root).findByRole('heading', { name: 'Dogfight', level: 1 }),
  ).toBeTruthy()
  root.remove()
})
