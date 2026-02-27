# llm-services

Ana projeden (`westaco-chatbot`) **bağımsız** çalışan LLM ve Embedding servisleri.

Ana projeye **hiç dokunulmaz**. URL'ler `weschatbot.cfg`'de yazıldığı gibi kalır.

---

## Mimari

```
chatbot_ui container
    │
    ├─► http://westaco-chatbot-vllm:9292/v1/chat/completions
    │       └── [westaco-chatbot-vllm container]
    │               Ollama → model: AlphaGaO/Qwen3-14B-GPTQ (alias: qwen2.5:3b)
    │
    └─► http://westaco-chatbot-vllm-embed:9290/v1/embeddings
            └── [westaco-chatbot-vllm-embed container]
                    Ollama → model: Qwen/Qwen3-Embedding-0.6B (alias: nomic-embed-text)

Tüm container'lar: westaco-chatbot-network (external)
```

---

## Gereksinimler

- Docker Desktop
- `westaco-chatbot-network` network'ü oluşturulmuş olmalı  
  (ana proje `docker compose up` yapıldığında otomatik oluşur)
- **İlk indirme:** ~2.2 GB disk alanı (qwen2.5:3b ~1.9GB + nomic-embed-text ~274MB)
- GPU yoksa CPU'da çalışır (qwen2.5:3b CPU'da makul hızda çalışır)

---

## Başlatma

```powershell
# 1. Ana proje network'ünün var olduğunu doğrula
docker network ls | Select-String "westaco-chatbot-network"

# Yoksa manuel oluştur:
# docker network create westaco-chatbot-network

# 2. llm-services klasörüne gir
cd C:\Users\huseyin.cenik\Desktop\projects\llm-services

# 3. Servisleri başlat (ilk seferinde modeller indirilir - uzun sürer)
docker compose up -d

# 4. İlerlemeyi izle
docker logs -f westaco-chatbot-vllm
docker logs -f westaco-chatbot-vllm-embed

# 5. Hazır olup olmadığını kontrol et
docker exec westaco-chatbot-vllm ollama list
docker exec westaco-chatbot-vllm-embed ollama list
```

---

## Servislerin hazır olduğunu test et

```powershell
# LLM testi (port 9292)
Invoke-RestMethod -Uri "http://localhost:9292/v1/chat/completions" `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"model":"AlphaGaO/Qwen3-14B-GPTQ","messages":[{"role":"user","content":"merhaba"}],"stream":false}'

# Embedding testi (port 9290)
Invoke-RestMethod -Uri "http://localhost:9290/v1/embeddings" `
  -Method POST `
  -ContentType "application/json" `
  -Body '{"model":"Qwen/Qwen3-Embedding-0.6B","input":"test"}'
```

---

## Durdurma

```powershell
cd C:\Users\huseyin.cenik\Desktop\projects\llm-services
docker compose down
```

Model verilerini silmeden durdurmak için `down` yeterli.  
Modelleri de silmek için: `docker compose down -v`

---

## Notlar

- Ollama `AlphaGaO/Qwen3-14B-GPTQ` ve `Qwen/Qwen3-Embedding-0.6B` model adlarını  
  `models/Modelfile.llm` ve `models/Modelfile.embed` ile alias olarak tanır.
- Ana projede (`weschatbot.cfg`) hiçbir URL veya model adı değişmez.
- GPU yoksa `qwen3:14b` CPU'da çalışır (~2-3 dk/yanıt). Hız için daha küçük  
  model kullanmak isterseniz `models/Modelfile.llm` içinde `FROM qwen3:1.7b` yapın.
