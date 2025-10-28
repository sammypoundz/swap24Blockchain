// scripts/deployEscrow.ts
import hre from "hardhat";
import { createWalletClient, http } from "viem";
import { privateKeyToAccount } from "viem/accounts";
import { sepolia } from "viem/chains";

async function main() {
  const privateKey = process.env.SEPOLIA_PRIVATE_KEY as `0x${string}`;
  const rpcUrl = process.env.SEPOLIA_RPC_URL as string;

  if (!privateKey || !rpcUrl) throw new Error("Missing .env values");

  const account = privateKeyToAccount(privateKey);
  const client = createWalletClient({
    account,
    chain: sepolia,
    transport: http(rpcUrl),
  });

  console.log("🚀 Deploying Escrow with:", account.address);

  // Read compiled contract
  const escrowArtifact = await hre.artifacts.readArtifact("Escrow");

  // Set your fee percentage (e.g., 2%)
  const feePercent = 2;

  // Deploy contract with owner + fee
  const deployHash = await client.deployContract({
    abi: escrowArtifact.abi,
    bytecode: escrowArtifact.bytecode,
    args: [account.address, feePercent], // pass fee in constructor
  });

  console.log("⏳ Waiting for confirmation...");
  const receipt = await client.waitForTransactionReceipt({ hash: deployHash });

  console.log("✅ Escrow deployed!");
  console.log("   Tx hash:", deployHash);
  console.log("   Contract address:", receipt.contractAddress);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
