export type Parked = { id: string; text: string; at: number }

declare module 'claude-code' {
  interface PluginState {
    parked: { items: Shaped<Parked[]> }
  }
}
