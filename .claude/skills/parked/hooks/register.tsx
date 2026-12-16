import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { Parked } from '../types'

const PANE = 'parked'
const MAX_ROWS = 12

// The list as the pane draws it. The copy that lasts is in `$.store`, one
// list per project folder, so a note parked here shows up in the next session.
const items = atom({ plugin: 'parked', key: 'items' } as const, [], {
  shape: 'items-1',
})

let storeKey = 'items'
// How many are parked, for the key hook, which has no time to ask the store.
let count = 0

const isParked = (value: unknown): value is Parked =>
  typeof value === 'object' &&
  value !== null &&
  typeof (value as Parked).id === 'string' &&
  typeof (value as Parked).text === 'string'

const oneLine = (text: string, width: number): string => {
  const flat = text.replace(/\s+/g, ' ').trim()

  return flat.length > width ? `${flat.slice(0, Math.max(1, width - 1))}…` : flat
}

const pane = (rows: number) =>
  ({
    id: PANE,
    title: 'Parked',
    focus: true,
    closeOnEscape: true,
    rows: Math.min(rows + 2, MAX_ROWS),
  }) as const

const load = async ($: EngineInterface): Promise<Parked[]> => {
  const stored = await $.store.get(storeKey)

  return Array.isArray(stored) ? stored.filter(isParked) : []
}

// Every change starts from the stored list, so two sessions in one project
// don't overwrite each other's notes with a stale copy.
const change = async (
  $: EngineInterface,
  edit: (list: Parked[]) => Parked[],
): Promise<Parked[]> => {
  const list = edit(await load($))
  await $.store.set(storeKey, list)
  await update($, items, () => list)
  count = list.length

  return list
}

const park = async ($: EngineInterface, text: string): Promise<void> => {
  const at = await $.clock.now()
  // Saved before the box is cleared, so a failed save loses nothing.
  const list = await change($, stored => [
    ...stored,
    { id: `${at}-${stored.length}`, text, at },
  ])
  const cleared = await $.prompt.fill({ text: '' })

  $.ui.toast(
    cleared.isFilled
      ? `Parked (${list.length}). Ctrl+S on an empty prompt lists them.`
      : `Parked (${list.length}), but the prompt could not be cleared.`,
  )
}

const take = async ($: EngineInterface, id: string): Promise<void> => {
  const item = (await load($)).find(one => one.id === id)

  if (item === undefined) {
    await change($, stored => stored)

    return
  }

  const box = await $.prompt.read()
  const filled = await $.prompt.fill(
    box.text.trim() === ''
      ? { text: item.text }
      : { text: `\n\n${item.text}`, mode: 'append' },
  )

  if (!filled.isFilled) {
    $.ui.toast('Could not put it in the prompt; it stays parked.')

    return
  }

  await change($, stored => stored.filter(one => one.id !== id))
  await $.ui.close({ id: PANE })
}

const drop = async ($: EngineInterface, id: string): Promise<void> => {
  const list = await change($, stored => stored.filter(one => one.id !== id))

  if (list.length === 0) {
    await $.ui.close({ id: PANE })
  }
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    storeKey = `items:${e.cwd}`
    await $.command.register({
      name: 'parked',
      description: 'List the prompts parked with Ctrl+S',
      immediate: true,
    })
    await change($, stored => stored)

    return next(e)
  })

  on('command.run', { command: 'parked' }, async $ => {
    const list = await change($, stored => stored)

    if (list.length === 0) {
      return { text: 'Nothing parked.', isTextDisplayOnly: true }
    }

    await $.ui.open(pane(list.length))

    return {}
  })

  // Ctrl+S at the prompt, taken from the built-in stash. The key has to be
  // answered within 50 ms, so the hook only reads the box and starts the work.
  // The pane is opened before the hook answers: that is what makes the open
  // the person's own, so it is placed in a narrow terminal too.
  on('ui.key', { component: 'Prompt', key: 's' }, async ($, e, next) => {
    if (e.ctrl !== true || e.shift === true || e.meta === true) {
      return next(e)
    }

    const box = await $.prompt.read()

    if (box.text.trim() !== '') {
      void park($, box.text).catch(() => {
        $.ui.toast('Parking failed; the prompt was left as it was.')
      })
    } else if (count > 0) {
      void $.ui.open(pane(count))
    } else {
      $.ui.toast('Nothing parked. Ctrl+S with text in the prompt parks it.')
    }

    return {}
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const list = await read($, items)

    if (list.length === 0 || e.props.hasSurvey) {
      return next(e)
    }

    const { Text } = $.ui.resolve(e)

    return <Text dimColor>{list.length} parked · Ctrl+S on an empty prompt</Text>
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Button, Text } = $.ui.resolve(e)
    const list = await read($, items)
    const width = Math.max(20, (e.props.bodyColumns ?? 60) - 14)

    return (
      <Box flexDirection="column">
        {list.length === 0 && <Text dimColor>Nothing parked.</Text>}
        {list.map((item, index) => (
          <Box gap="sm">
            {index < 9 ? (
              <Button
                key={`take-${item.id}`}
                plain
                hotkey={String(index + 1)}
                label={oneLine(item.text, width)}
                onPress={() => take($, item.id)}
              />
            ) : (
              <Button
                key={`take-${item.id}`}
                plain
                label={oneLine(item.text, width)}
                onPress={() => take($, item.id)}
              />
            )}
            <Button
              key={`drop-${item.id}`}
              label="Drop"
              onPress={() => drop($, item.id)}
            />
          </Box>
        ))}
        {list.length > 0 && (
          <Text dimColor>
            A number puts that one back in the prompt. Esc closes.
          </Text>
        )}
      </Box>
    )
  })
}
