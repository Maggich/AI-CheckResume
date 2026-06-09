Сделай стабильный production-ready микросервис для AI-проверки резюме кандидатов.

Цель проекта:
Микросервис принимает PDF или DOCX резюме кандидата, извлекает из него текст, проверяет по требованиям вакансии через локальную LLM Ollama и возвращает структурированный JSON-результат: подходит кандидат или нет, какие навыки найдены, каких обязательных навыков не хватает, оценку совпадения и сообщение для HR.

Важно:

* Нельзя использовать OpenAI, Gemini, Claude или любые внешние AI API.
* Всё должно работать локально.
* LLM должна работать через Ollama.
* Резюме не должно отправляться во внешние сервисы.
* Проект должен запускаться в Docker.
* Проект должен быть микросервисом с REST API.
* Нужно сделать чистую архитектуру, чтобы этот сервис потом можно было подключить к другому backend/frontend.
* Нужен стабильный рабочий продукт, который можно отдать другому человеку для тестирования через Docker.

Технологии:

* Python 3.11+
* FastAPI
* Uvicorn
* PyMuPDF для PDF
* python-docx для DOCX
* Pydantic
* requests или httpx
* Docker
* docker-compose
* Ollama как отдельный контейнер
* Модель по умолчанию: qwen2.5:7b

Структура проекта должна быть такой:

resume-screening-service/
app/
main.py
config.py
schemas.py
services/
file_reader.py
llm_client.py
screening_service.py
utils/
json_parser.py
uploads/
Dockerfile
docker-compose.yml
requirements.txt
README.md
.env.example

Нужные endpoints:

1. GET /health

Возвращает:
{
"status": "ok",
"service": "resume-screening-service"
}

2. POST /screen-resume

Принимает multipart/form-data:

* file: PDF или DOCX файл резюме
* vacancy_title: название вакансии
* required_skills: строка через запятую, например "Python,Django,PostgreSQL,Git"
* optional_skills: строка через запятую, например "Docker,FastAPI,React"
* min_experience_years: число, например 1

Возвращает JSON:

{
"candidate": {
"full_name": "string | null",
"email": "string | null",
"phone": "string | null"
},
"vacancy": {
"title": "Junior Python Developer",
"required_skills": ["Python", "Django", "PostgreSQL", "Git"],
"optional_skills": ["Docker", "FastAPI"],
"min_experience_years": 1
},
"screening": {
"decision": "pass | reject | review",
"score": 0,
"matched_required_skills": [],
"missing_required_skills": [],
"matched_optional_skills": [],
"experience_years_detected": null,
"reason": "",
"hr_message": ""
},
"meta": {
"filename": "",
"file_type": "pdf | docx",
"llm_model": "qwen2.5:7b"
}
}

Логика решения:

* Если совпадение обязательных навыков >= 80% и опыт подходит → decision = "pass"
* Если совпадение обязательных навыков от 50% до 79% → decision = "review"
* Если совпадение обязательных навыков меньше 50% → decision = "reject"
* Если LLM не уверена или данные в резюме неполные → decision = "review"
* Нельзя выдумывать навыки, опыт, email или телефон
* Если данных нет в резюме, вернуть null или пустой массив

Важно:
AI не должен писать, что человек окончательно отклонён. Нужно писать, что кандидат не рекомендован к следующему этапу по результатам автоматической проверки. Финальное решение должен принимать HR.

Нужна защита:

* Принимать только .pdf и .docx
* Ограничить размер файла до 10 MB
* Если файл пустой или текст не извлечён — вернуть ошибку
* Если Ollama недоступна — вернуть понятную ошибку
* Если LLM вернула сломанный JSON — попытаться вытащить JSON из текста, если не получилось — вернуть decision = "review" и reason = "Не удалось надёжно обработать ответ модели"
* Добавить timeout для запроса к Ollama
* Не хранить файлы навсегда, после обработки можно удалять файл

Промпт для локальной LLM должен быть внутри screening_service.py.

System prompt для LLM:

Ты локальный HR screening assistant.
Твоя задача — проверить резюме кандидата по требованиям вакансии.
Ты не принимаешь финальное решение о найме.
Ты только даёшь рекомендацию для HR.

Правила:

1. Не выдумывай факты.
2. Используй только информацию из резюме.
3. Если навык явно не указан, считай, что он не подтверждён.
4. Если опыт не указан явно, верни null.
5. Не делай выводы по имени, полу, возрасту, национальности, фото, адресу, религии или другим личным признакам.
6. Оценивай только профессиональные требования: навыки, опыт, технологии, образование, проекты.
7. Верни только валидный JSON.
8. Не добавляй текст до или после JSON.

Формат ответа LLM:

{
"candidate": {
"full_name": null,
"email": null,
"phone": null
},
"screening": {
"decision": "pass | reject | review",
"score": 0,
"matched_required_skills": [],
"missing_required_skills": [],
"matched_optional_skills": [],
"experience_years_detected": null,
"reason": "",
"hr_message": ""
}
}

Нужно сделать README.md с инструкцией:

1. Как запустить:
   docker compose up --build

2. Как скачать модель:
   docker exec -it ollama ollama pull qwen2.5:7b

3. Как открыть Swagger:
   http://localhost:8000/docs

4. Пример curl-запроса:

curl -X POST "http://localhost:8000/screen-resume" 
-F "file=@resume.pdf" 
-F "vacancy_title=Junior Python Developer" 
-F "required_skills=Python,Django,PostgreSQL,Git" 
-F "optional_skills=Docker,FastAPI" 
-F "min_experience_years=1"

Docker Compose должен поднимать:

* resume-screening-service
* ollama

Ollama должен быть доступен для backend по адресу:
http://ollama:11434

В .env.example добавить:
OLLAMA_BASE_URL=http://ollama:11434
OLLAMA_MODEL=qwen2.5:7b
MAX_FILE_SIZE_MB=10
LLM_TIMEOUT_SECONDS=120

Сделай код полностью рабочим, без псевдокода.
Добавь обработку ошибок.
Добавь типизацию.
Добавь понятные комментарии только там, где они реально нужны.


Структура:

main backend / сайт
        ↓
POST /screen-resume
        ↓
resume-screening-service
        ↓
Ollama local LLM
        ↓
JSON результат