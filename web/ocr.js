window.readKtmText = async function (imageDataUrl) 
{
  if (!window.Tesseract) 
  {
    throw new Error("Tesseract.js belum dimuat.");
  }

  const result = await window.Tesseract.recognize(
    imageDataUrl,
    "eng",
    {
      logger: (message) => console.log(message)
    }
  );

  return result.data.text || "";
};
