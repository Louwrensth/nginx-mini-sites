const responsePanel = document.querySelector("#response");
const refreshButton = document.querySelector("#refresh");

async function queryBackend() {
  refreshButton.disabled = true;
  responsePanel.textContent = "Waiting for backend…";

  try {
    const response = await fetch("/demo-api/", {
      headers: { Accept: "application/json, text/plain;q=0.9" },
    });
    const body = await response.text();

    if (!response.ok) {
      throw new Error(`Backend returned HTTP ${response.status}: ${body}`);
    }

    try {
      responsePanel.textContent = JSON.stringify(JSON.parse(body), null, 2);
    } catch {
      responsePanel.textContent = body || "Backend returned an empty response.";
    }
  } catch (error) {
    responsePanel.textContent = error instanceof Error ? error.message : String(error);
  } finally {
    refreshButton.disabled = false;
  }
}

refreshButton.addEventListener("click", queryBackend);
queryBackend();