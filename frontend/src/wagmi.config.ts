// src/wagmi.config.ts
import { http, createConfig } from '@wagmi/core'
import { mainnet, sepolia } from 'viem/chains'
import { injected } from '@wagmi/connectors'

export const config = createConfig({
  chains: [mainnet, sepolia],
  connectors: [
    injected(), // MetaMask, Brave, Coinbase extension
  ],
  transports: {
    [mainnet.id]: http(),
    [sepolia.id]: http(),
  },
})
