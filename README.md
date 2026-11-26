
# Restaurant RDB — Distributed Restaurant Database

![Python](https://img.shields.io/badge/Python-3.12-blue)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-336791)
![FastAPI](https://img.shields.io/badge/FastAPI-009688)
![Docker](https://img.shields.io/badge/Docker-2496ED)
![Tests](https://img.shields.io/badge/Tests-11%20passed-brightgreen)
![Status](https://img.shields.io/badge/Stage-t--3-orange)

## О проекте

Распределённая информационная система сети ресторанов,
разрабатываемая в рамках университетского курса
«Распределённые базы данных».

Система обеспечивает локальное обслуживание заказов
в ресторанах, централизованное хранение справочников
и консолидацию данных о продажах.

## Команда

НИУ ВШЭ — МИЭМ имени А. Н. Тихонова.

Группа МКС263, бригада № 22.

- Федотенков Алексей
- Румянцев Дмитрий
- Пожар Максим

## Архитектура

```mermaid
flowchart TD
    Client["Swagger UI / API Client"]
    API["FastAPI Backend :8001"]

    C[("Central PostgreSQL :5433")]
    R1[("Restaurant 1 :5434")]
    R2[("Restaurant 2 :5435")]

    Client --> API
    API --> C
    API --> R1
    API --> R2

    C -->|FDW / Catalog Sync| R1
    C -->|FDW / Catalog Sync| R2

    R1 -->|Logical Replication| C
    R2 -->|Logical Replication| C
```

### Узлы распределённой базы данных

| Узел | Контейнер | Порт |
|---|---|---|
| Центральный офис | restaurant-central | 5433 |
| Ресторан № 1 | restaurant-node1 | 5434 |
| Ресторан № 2 | restaurant-node2 | 5435 |

## Технологический стек

- Python 3.12
- PostgreSQL 16
- FastAPI
- Psycopg 3
- Pydantic
- Uvicorn
- Docker Compose
- pytest
- PostgreSQL Logical Replication
- PostgreSQL Foreign Data Wrapper

## Реализованные возможности

- Горизонтальная фрагментация операционных данных.
- Производная фрагментация позиций меню.
- Локальное создание заказов.
- Добавление блюд в заказ.
- Автоматический расчёт стоимости заказа.
- Регистрация платежей.
- Контроль целостности данных.
- Первоначальная синхронизация справочников через FDW.
- Логическая репликация заказов и платежей.
- Консолидированная аналитика продаж.
- REST API с интерактивной документацией Swagger.
- Автоматизированное интеграционное тестирование.

## Структура проекта

```text
restaurant-rdb/
├── backend/
│   ├── __init__.py
│   ├── database.py
│   ├── main.py
│   ├── schemas.py
│   ├── requirements.txt
│   └── .env.example
├── sql/
│   ├── 01_common.sql
│   ├── 02_central.sql
│   ├── 03_restaurant1.sql
│   ├── 04_restaurant2.sql
│   ├── 05_seed.sql
│   ├── 06_replication.sql
│   ├── 07_triggers.sql
│   ├── 08_fdw.sql
│   ├── 09_catalog_sync.sql
│   ├── 10_seed_local.sql
│   ├── 11_publications.sql
│   └── 12_subscriptions.sql
├── tests/
│   └── test_api.py
├── docs/
├── .env.example
├── .gitignore
├── docker-compose.yml
└── README.md
```

## Запуск инфраструктуры

Создайте локальные файлы конфигурации:

```powershell
Copy-Item .env.example .env
Copy-Item backend/.env.example backend/.env
```

Замените CHANGE_ME собственными паролями.
Пароль PostgreSQL в обоих файлах должен совпадать.

Запустите контейнеры:

```powershell
docker compose up -d
docker compose ps
```

Для чистого развёртывания необходимо дополнительно
инициализировать схемы БД, загрузить тестовые данные,
настроить FDW, публикации и подписки.

SQL-скрипты находятся в каталоге sql/.
Секреты передаются через переменные psql:

- reader_password
- repl_password
- restaurant_id
- conn_r1
- conn_r2

Порядок инициализации описывается в документации проекта.
Повторная инициализация существующих баз не требуется.

## Запуск Backend

В корневом каталоге проекта:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r backend/requirements.txt
python -m uvicorn backend.main:app --reload --port 8001
```

Для работы Backend требуется предварительно
инициализированная распределённая БД.

### Адреса

- API: http://127.0.0.1:8001
- Swagger UI: http://127.0.0.1:8001/docs
- Health Check: http://127.0.0.1:8001/health
- OpenAPI: http://127.0.0.1:8001/openapi.json

## REST API

| Method | Endpoint | Description |
|---|---|---|
| GET | / | Информация об API |
| GET | /health | Проверка трёх узлов |
| GET | /restaurants | Список ресторанов |
| GET | /restaurants/{restaurant_id}/menu | Меню |
| GET | /restaurants/{restaurant_id}/staff | Сотрудники |
| GET | /restaurants/{restaurant_id}/tables | Столы |
| GET | /restaurants/{restaurant_id}/orders | Заказы |
| POST | /restaurants/{restaurant_id}/orders | Создание заказа |
| POST | /restaurants/{restaurant_id}/orders/{order_id}/items | Добавление блюда |
| POST | /restaurants/{restaurant_id}/orders/{order_id}/payments | Регистрация платежа |
| GET | /reports/sales | Сводный отчёт |

## Тестирование

```powershell
python -m pytest tests -v
```

Тесты требуют работающих узлов PostgreSQL
и подготовленных демонстрационных данных.

Результат контрольного прогона от 26.11.2026:

```text
11 passed, 1 warning in 1.26s
```

Проверены доступность узлов, получение меню,
локальные заказы, сводная отчётность,
валидация данных и запрет изменения закрытого заказа.

## Результаты контрольного сценария

| Ресторан | Заказы | Выручка |
|---|---:|---:|
| Ресторан № 1 | 3 | 2490 руб. |
| Ресторан № 2 | 2 | 1060 руб. |
| Итого | 5 | 3550 руб. |

Данные получены при ручном тестировании
и проверке логической репликации.

## Этапы разработки

- [x] t-0 — Презентация проекта
- [x] t-1 — Постановка задачи
- [x] t-2 — Проектирование и развёртывание БД
- [x] t-3 — Разработка и тестирование Backend API
- [ ] t-4 — Генерация синтетических данных
- [ ] t-5 — Разработка серверной части
- [ ] t-6 — Разработка клиентской части
- [ ] t-7 — Итоговое тестирование и отчёт

## Ограничения текущей версии

- Учебный локальный стенд.
- Авторизация пользователей пока не реализована.
- Полноценный клиентский интерфейс не реализован.
- Периодическое обновление справочников не настроено.
- Бонусная подсистема не входит в реализованное API.
- Чистое развёртывание после параметризации секретов
  требует дополнительной проверки.

## Документация

Отчёт по заданию t-3 размещается в каталоге docs/.

## Безопасность

Локальные файлы .env исключены из Git.
Пароли не должны храниться в исходном коде.
Порты PostgreSQL привязаны к localhost.

## Назначение

Учебный проект НИУ ВШЭ.
