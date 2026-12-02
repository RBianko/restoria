# Для Claude

Всё, что Claude увидит в начале каждой сессии (хук `tools/claude_inbox.py`).

## Как оставить задачу

- **Пометка у места** — прямо в любой заметке, рядом со строкой, о которой речь: `%% claude: подними Cospar броню %%`. В режиме чтения не видна.
- **Задача в бэклог** — строка в любой заметке или здесь: `- [ ] починить дроп Burgal #claude`.
- Claude, взяв в работу, ставит `- [/]`; закончив — `- [x]` и номер коммита; пометку `%% claude %%` удаляет и пишет, что сделал.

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

