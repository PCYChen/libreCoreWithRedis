-- Schema inferred from BookDaoImpl SQL (the repo had no DDL).
-- Applied by start.sh against the myjdbc database on Linux;
-- CREATE TABLE IF NOT EXISTS makes it safe to run on every start.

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
