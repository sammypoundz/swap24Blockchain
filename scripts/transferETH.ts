import hre from "hardhat";

const transferContract = "<TRANSFER_CONTRACT_ADDRESS>";
const recipient = "<YOUR_METAMASK_WALLET_ADDRESS>";

async function main() {
  const [signer] = await hre.ethers.getSigners();
  const transfer = await hre.ethers.getContractAt("Transfer", transferContract, signer);

  const tx = await transfer.transferETH(recipient, hre.ethers.parseEther("0.01"), {
    value: hre.ethers.parseEther("0.01"),
  });
  await tx.wait();

  console.log(`✅ Sent 0.01 ETH to ${recipient}`);
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
