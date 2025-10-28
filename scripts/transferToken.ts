import hre from "hardhat";

const transferContract = "<TRANSFER_CONTRACT_ADDRESS>";
const tokenAddress = "<MOCKTOKEN_ADDRESS>";
const recipient = "<YOUR_METAMASK_WALLET_ADDRESS>";

async function main() {
  const [signer] = await hre.ethers.getSigners();
  const transfer = await hre.ethers.getContractAt("Transfer", transferContract, signer);

  const tx = await transfer.transferToken(tokenAddress, recipient, hre.ethers.parseEther("10"));
  await tx.wait();

  console.log(`✅ Sent 10 MUSD to ${recipient}`);
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
