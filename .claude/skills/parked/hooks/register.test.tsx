import { expect, mock, test } from 'claude-code/testing'

// The test kit cannot raise `ui.key`, so Ctrl+S itself is checked in a live
// session. This covers the list: what was parked shows up, and taking one
// puts it back in the prompt and unparks it.
test('a parked draft is listed, and taking it fills the prompt and unparks it', async ($, on) => {
  let box = ''

  mock.store(on, {
    'items:/work': [
      { id: 'a', text: 'look at the flaky login test later', at: 1 },
      { id: 'b', text: 'second thing', at: 2 },
    ],
  })
  on('command.register', () => ({ value: { command: 'parked' } }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('ui.toast', () => ({ value: undefined }))
  on('ui.close', () => ({ value: undefined }))
  on('prompt.read', () => ({ value: { text: box, cursor: box.length } }))
  on('prompt.fill', (_, e) => {
    box = e.mode === 'append' ? box + e.text : e.text

    return { isFilled: true, text: box, cursor: box.length }
  })

  await $.session.start({ cwd: '/work', surface: 'terminal', isInteractive: true })

  const ui = await $.ui.mount({
    plugin: 'parked',
    component: 'Pane',
    requestId: 'parked',
    surface: 'terminal',
    props: {
      title: 'Parked',
      isFocused: true,
      bodyColumns: 60,
      placement: 'dock',
      scroll: { offset: 0, bodyRows: 20 },
      view: {},
    },
  })

  expect((await ui.find({ type: 'Button', text: /flaky login/ }))?.text).toBe(
    'look at the flaky login test later',
  )

  await ui.press({ key: 'take-a' })
  expect(box).toBe('look at the flaky login test later')
  expect(await ui.find({ type: 'Button', text: /flaky login/ })).toBeUndefined()

  // With a draft already in the box, the next one is added after it.
  await ui.press({ key: 'take-b' })
  expect(box).toBe('look at the flaky login test later\n\nsecond thing')
  await ui.unmount()
})
