// scripts/releaseOrCancel.ts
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

  console.log("🚀 Acting with account:", account.address);

  const escrowAddress = "YOUR_ESCROW_CONTRACT_ADDRESS";
  const tradeId = 1; // Trade ID created earlier

  const escrowArtifact = await hre.artifacts.readArtifact("Escrow");

  // ---- Buyer releasing funds ----
  const releaseHash = await client.writeContract({
    address: escrowAddress as `0x${string}`,
    abi: escrowArtifact.abi,
    functionName: "release",
    args: [tradeId],
  });
  console.log("✅ Buyer released funds, tx:", releaseHash);

  // ---- OR Seller cancelling ----
  // const cancelHash = await client.writeContract({
  //   address: escrowAddress as `0x${string}`,
  //   abi: escrowArtifact.abi,
  //   functionName: "cancel",
  //   args: [tradeId],
  // });
  // console.log("✅ Seller cancelled trade, tx:", cancelHash);
}

main().catch(err => {
  console.error(err);
  process.exit(1);
});
