import { createConfig, http } from 'wagmi'
import { sepolia } from 'wagmi/chains'
import { injected } from 'wagmi/connectors'

export const config = createConfig({
  chains: [sepolia],
  connectors: [
    injected(), // MetaMask or other injected wallet
  ],
  transports: {
    [sepolia.id]: http(), // default Sepolia RPC
  },
})
