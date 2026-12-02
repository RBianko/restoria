# Для Claude

Всё, что Claude увидит в начале каждой сессии (хук `tools/claude_inbox.py`).

## Как оставить задачу

- **Комментарий к тексту** — выдели текст → **Cmd+Shift+M** (или правый клик → Track changes → Insert comment) → пиши. Выделение подсветится, комментарий появится в панели Track Changes.
- **Задача в бэклог** — **Cmd+Shift+K** (или правый клик → «Задача для Claude»): строка `- [ ] … #claude`.
- Мои ответы приходят в ту же ветку комментария, правки — предложениями с ✓/✗ в той же панели.

## Открытые

```tasks
not done
tags include #claude
group by status.type
short mode
```

## Сделано за 14 дней

```tasks
done
tags include #claude
done after 14 days ago
short mode
```

## Бэклог

