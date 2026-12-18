-- Schema inferred from BookDaoImpl SQL (the repo had no DDL).
-- Runs automatically on first MySQL container start via
-- /docker-entrypoint-initdb.d/init.sql (see docker-compose.yml).

CREATE TABLE IF NOT EXISTS book (
    book_id            INT AUTO_INCREMENT PRIMARY KEY,
    title              VARCHAR(255),
    author             VARCHAR(255),
    image_url          VARCHAR(512),
    price              INT,
    published_date     TIMESTAMP NULL,
    created_date       TIMESTAMP NULL,
    last_modified_date TIMESTAMP NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
