CREATE DATABASE IF NOT EXISTS social_network;
USE social_network;

CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);

CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (post_id)
        REFERENCES posts(post_id)
        ON DELETE CASCADE,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);

CREATE TABLE friends (
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    status VARCHAR(20) NOT NULL,

    PRIMARY KEY (user_id, friend_id),

    CHECK (status IN ('pending', 'accepted')),
    CHECK (user_id <> friend_id),

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE,

    FOREIGN KEY (friend_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);

CREATE TABLE likes (
    user_id INT NOT NULL,
    post_id INT NOT NULL,

    PRIMARY KEY (user_id, post_id),

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE,

    FOREIGN KEY (post_id)
        REFERENCES posts(post_id)
        ON DELETE CASCADE
);

CREATE INDEX idx_post_created_at
ON posts(created_at);

CREATE VIEW vw_UserInfo AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

CREATE VIEW vw_PostStatistics AS
SELECT
    p.post_id,
    p.content,
    u.username,
    COUNT(DISTINCT l.user_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
JOIN users u
ON u.user_id = p.user_id
LEFT JOIN likes l
ON l.post_id = p.post_id
LEFT JOIN comments c
ON c.post_id = p.post_id
GROUP BY
    p.post_id,
    p.content,
    u.username;

DELIMITER $$

CREATE PROCEDURE sp_AddUser(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    IF EXISTS (
        SELECT 1
        FROM users
        WHERE email = p_email
    ) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email da ton tai';

    ELSE

        INSERT INTO users(username, password, email)
        VALUES(p_username, p_password, p_email);

    END IF;

END$$

CREATE PROCEDURE sp_CreatePost(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_post_id INT
)
BEGIN

    INSERT INTO posts(user_id, content)
    VALUES(p_user_id, p_content);

    SET p_post_id = LAST_INSERT_ID();

END$$

CREATE PROCEDURE sp_GetFriends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN

    SELECT
        u.username,
        u.email
    FROM friends f
    JOIN users u
    ON u.user_id = f.friend_id
    WHERE f.user_id = p_user_id
    AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;

END$$

DELIMITER ;

INSERT INTO users(username, password, email)
VALUES
    ('alice', '$2b$10$hashedpassword1', 'alice@example.com'),
    ('toro', '$2b$10$hashedpassword2', 'toro@example.com'),
    ('flo ','$2b$10$hashedpassword3', 'flo@example.com');

INSERT INTO posts(user_id, content)
VALUES
    (1, 'Xin chao moi nguoi, minh la toro'),
    (2, 'Hom nay troi dep qua'),
    (3, 'Ai co tai lieu hoc MySQL khong chia se minh voi!');

INSERT INTO comments(post_id, user_id, content)
VALUES
    (1, 2, 'Chao Alice, minh la toro'),
    (1, 3, 'Chao mung ban den voi mang xa hoi!'),
    (2, 1, 'Dung roi, hom nay dep that!'),
    (3, 1, 'Minh co, de minh gui cho ban nhe!'),
    (3, 2, 'Trang web hihihihhihih kha on do flo!');

INSERT INTO likes(user_id, post_id)
VALUES
    (2, 1),
    (3, 1),
    (1, 2),
    (3, 2),
    (1, 3),
    (2, 3);

INSERT INTO friends(user_id, friend_id, status)
VALUES
    (1, 2, 'accepted'),
    (2, 1, 'accepted'),
    (1, 3, 'accepted'),
    (3, 1, 'accepted'),
    (2, 3, 'pending');

CALL sp_AddUser(
    'vanheoin',
    '123456',
    'vanheoin@example.com'
);

SET @new_post_id = 0;

CALL sp_CreatePost(
    1,
    'Day la bai viet moi cua Alice',
    @new_post_id
);

SELECT @new_post_id;

CALL sp_GetFriends(1, 10, 0);

SELECT * FROM vw_UserInfo;

SELECT * FROM vw_PostStatistics;