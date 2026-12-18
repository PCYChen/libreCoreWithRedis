# libreCoreWithRedis

A library management REST API with Redis caching and a Redis Sorted Set hot-search ranking.

This is the Redis version of my libreCore library system: book data lives in MySQL, single-book reads are cached in Redis, and every book lookup increments that book's score in a Redis Sorted Set so the most-searched books can be listed.

## Tech stack

| Layer | Technology |
| --- | --- |
| Backend | Java 21, Spring Boot 4.0.1, Spring Web MVC |
| Data access | Spring JdbcTemplate (`NamedParameterJdbcTemplate`), hand-written SQL |
| Database | MySQL 8.0, database `myjdbc`, table `book` |
| Cache / ranking | Redis (Spring Cache + `StringRedisTemplate`), Sorted Set |
| Startup | Linux shell script (`start.sh` / `stop.sh`), no Docker |
| Tests | JUnit 5, Mockito |

Note: the pom includes Spring Data JPA and Bean Validation starters, but the code does not use them — there are no JPA entities and no validation annotations. Data access is JdbcTemplate with a `RowMapper`.

## How Redis is used

Two separate uses, on purpose:

**1. Read cache (`LibraryService`, Spring Cache)**
- `GET /books/{bookId}` is `@Cacheable(value = "books", key = "#bookId")` — a cache hit skips MySQL entirely.
- `PUT /books/{bookId}` is `@CachePut` — the cache is refreshed with the updated book.
- `DELETE /books/{bookId}` is `@CacheEvict` — the cached entry is removed.
- Cache TTL is 600 seconds (`spring.cache.redis.time-to-live=600000`).
- A missing book is not cached (`unless = "#result == null"`), so a later create is visible immediately.

**2. Hot-search ranking (`BookRankingService`, Sorted Set)**
- Key: `book:ranking`, member = book id, score = number of times the book was looked up.
- Every `GET /books/{bookId}` runs `ZINCRBY book:ranking 1 <bookId>`.
- `GET /books/hot-searches?limit=10` runs `ZREVRANGE book:ranking 0 9 WITHSCORES` and returns the top books, highest score first.
- The ranking has no TTL and no reset; it is a cumulative counter. MySQL stays the source of truth for book data — Redis only holds the cache and the ranking, so losing Redis loses speed and ranking history, not books.

## API

Base URL: `http://localhost:8080`

| Method | Path | Description | Success |
| --- | --- | --- | --- |
| GET | `/books/{bookId}` | Get one book (cached; increments ranking score) | 200, or 404 if not found |
| POST | `/books` | Create a book | 201 |
| PUT | `/books/{bookId}` | Update a book (refreshes cache) | 200, or 404 if not found |
| DELETE | `/books/{bookId}` | Delete a book (evicts cache) | 204 |
| GET | `/books/hot-searches?limit=10` | Top searched books with scores | 200 |

There is no list-all-books endpoint.

### Create a book

Request:

```json
{
  "title": "Clean Code",
  "author": "Robert C. Martin",
  "imageUrl": "https://example.com/clean-code.jpg",
  "price": 450,
  "publishedDate": "2008-08-01 00:00:00"
}
```

Response (201):

```json
{ "message": "Book created successfully", "bookId": "1" }
```

### Hot searches

`GET /books/hot-searches?limit=3` returns the top 3 book ids with their lookup counts, highest first.

## Run on Linux (one command, no Docker)

Prerequisites: Java 21, MySQL 8, and Redis installed on the machine.

```bash
cp .env.sample .env
# Edit .env and set DB_USERNAME and DB_PASSWORD
chmod +x start.sh stop.sh
./start.sh
```

`start.sh` does everything in order:

1. Loads `.env` (Spring Boot does not read `.env` by itself)
2. Starts the MySQL and Redis systemd services if they are not running
3. Waits until MySQL and Redis answer ping
4. Creates the `myjdbc` database and the `book` table (`db/init.sql`) if they do not exist
5. Builds the jar with `./mvnw -DskipTests package` and runs it on http://localhost:8080

Run it in the background instead:

```bash
./start.sh --background   # writes app.pid and app.log
./stop.sh                 # stops the app; MySQL and Redis keep running
```

Try it:

```bash
curl -X POST http://localhost:8080/books \
  -H "Content-Type: application/json" \
  -d '{"title":"Clean Code","author":"Robert C. Martin","price":450}'

curl http://localhost:8080/books/1
curl "http://localhost:8080/books/hot-searches?limit=10"
```

Local defaults in `application.properties` point at `localhost:3306/myjdbc` and Redis at `localhost:6379`, which matches a plain Linux install.

## Tests

```bash
./mvnw test
```

- `service/BookRankingServiceTest` — verifies the ranking key, `ZINCRBY` +1 per lookup, and top-N range calculation
- `service/LibraryServiceTest` — verifies create / get / update / delete delegate to the DAO correctly

These are Mockito unit tests and need no MySQL or Redis. The existing `LibrecorewithredisApplicationTests.contextLoads` is a full `@SpringBootTest`, so it needs MySQL and Redis reachable (start them first, for example with `./start.sh --background`) or it will fail to load the context.

## Known limitations

- No input validation: `BookRequest` has no validation annotations and the controller does not use `@Valid`, so an empty or invalid body is not rejected with a 400.
- `GET /books/{bookId}` increments the ranking score even when the book does not exist (the increment runs before the null check).
- `DELETE /books/{bookId}` always returns 204, even if the id did not exist.
- No global exception handler; unexpected errors surface as the framework default.
- The ranking never expires or resets, so old popular books stay on top.
