const messages = document.getElementById("messages");
const input = document.getElementById("msg");
const sendBtn = document.getElementById("send");

function addMsg(text, who="bot"){
  const div = document.createElement("div");
  div.className = "msg " + (who==="me" ? "me":"bot");
  div.textContent = text;
  messages.appendChild(div);
  messages.scrollTop = messages.scrollHeight;
}

async function askServer(q){
  const res = await fetch("/chat", {
    method:"POST",
    headers:{"Content-Type":"application/json; charset=utf-8"},
    body: JSON.stringify({message:q})
  });
  return await res.json();
}

sendBtn.addEventListener("click", async () => {
  const text = input.value.trim();
  if(!text) return;
  addMsg(text, "me");
  input.value = "";
  const data = await askServer(text);
  addMsg(data.answer || "Sin respuesta.");
});

input.addEventListener("keydown", (e)=>{
  if(e.key==="Enter"){ sendBtn.click(); }
});

document.querySelectorAll(".suggestions button").forEach(btn=>{
  btn.addEventListener("click", ()=>{
    input.value = btn.dataset.q;
    sendBtn.click();
  });
});

addMsg("Hola. Pregunta sobre siembra, riego, fertilización, plagas, enfermedades, suelo o postcosecha. Menciona tu cultivo.");