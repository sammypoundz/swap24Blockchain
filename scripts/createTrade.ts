// scripts/createTrade.ts
import hre from "hardhat";
import { createWalletClient, http } from "viem";
import { privateKeyToAccount } from "viem/accounts";
import { sepolia } from "viem/chains";

async function main() {
  const privateKey = process.env.SEPOLIA_PRIVATE_KEY as `0x${string}`;
  const rpcUrl = process.env.SEPOLIA_RPC_URL as string;
  if (!privateKey || !rpcUrl) throw new Error("Missing .env values");

  const account = privateKeyToAccount(privateKey);
  const client = createWalletClient({ account, chain: sepolia, transport: http(rpcUrl) });

  console.log("🚀 Using seller account:", account.address);

  const escrowAddress = "YOUR_ESCROW_CONTRACT_ADDRESS";
  const mockTokenAddress = "YOUR_MOCKTOKEN_ADDRESS";
  const buyer = "BUYER_WALLET_ADDRESS"; // e.g., another MetaMask account
  const amount = BigInt(100 * 10 ** 18); // 100 tokens

  // Load ABIs
  const escrowArtifact = await hre.artifacts.readArtifact("Escrow");
  const tokenArtifact = await hre.artifacts.readArtifact("MockToken");

  // 1. Approve escrow contract to spend seller's tokens
  const approveHash = await client.writeContract({
    address: mockTokenAddress as `0x${string}`,
    abi: tokenArtifact.abi,
    functionName: "approve",
    args: [escrowAddress, amount],
  });
  console.log("✅ Approved Escrow to spend tokens, tx:", approveHash);

  // 2. Create trade in Escrow
  const createTradeHash = await client.writeContract({
    address: escrowAddress as `0x${string}`,
    abi: escrowArtifact.abi,
    functionName: "createTrade",
    args: [mockTokenAddress, buyer, amount],
  });

  console.log("✅ Trade created! Tx:", createTradeHash);
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
