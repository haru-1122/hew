-- RebootGalaxy ER図 (2026-10-24) / MySQL 8.0.16以降向け
-- 実行前に既存のデータベースを選択してください。このファイルはCREATE DATABASEを含みません。
-- 型・桁数・ID自動採番・一部制約は、ER図に未指定のため実装用に補完しています。
-- 料金の単位、status・*_type・plan_typeの許容値は原資料で未確定です。
-- updated_at は初期値のみ設定します。更新時はアプリケーション側で更新してください。

CREATE TABLE users (
    user_id           BIGINT NOT NULL AUTO_INCREMENT,
    email             VARCHAR(320) NOT NULL,
    username          VARCHAR(100) NOT NULL,
    profile_image_url VARCHAR(2048) NULL,
    bio               TEXT NULL,
    created_at        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    is_deleted        BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ideas (
    idea_id              BIGINT NOT NULL AUTO_INCREMENT,
    seller_id            BIGINT NOT NULL,
    title                VARCHAR(200) NOT NULL,
    description          TEXT NOT NULL,
    category             VARCHAR(100) NULL,
    thumbnail_url        VARCHAR(2048) NOT NULL,
    attachment_url       VARCHAR(2048) NULL,
    terms                TEXT NOT NULL,
    price                DECIMAL(12, 2) NOT NULL,
    sale_type            VARCHAR(50) NOT NULL,
    deadline             DATETIME(6) NOT NULL,
    selected_proposal_id BIGINT NULL,
    status               VARCHAR(50) NOT NULL,
    created_at           DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at           DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (idea_id),
    KEY ix_ideas_seller_id (seller_id),
    KEY ix_ideas_selected_proposal (idea_id, selected_proposal_id),
    CONSTRAINT fk_ideas_seller FOREIGN KEY (seller_id) REFERENCES users (user_id),
    CONSTRAINT ck_ideas_price CHECK (price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE proposals (
    proposal_id BIGINT NOT NULL AUTO_INCREMENT,
    idea_id     BIGINT NOT NULL,
    proposer_id BIGINT NOT NULL,
    title       VARCHAR(200) NOT NULL,
    content     TEXT NOT NULL,
    created_at  DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at  DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (proposal_id),
    UNIQUE KEY uq_proposals_idea_proposal (idea_id, proposal_id),
    KEY ix_proposals_proposer_id (proposer_id),
    CONSTRAINT fk_proposals_idea FOREIGN KEY (idea_id) REFERENCES ideas (idea_id),
    CONSTRAINT fk_proposals_proposer FOREIGN KEY (proposer_id) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 循環参照を避けるため、両テーブル作成後に選定応募案の外部キーを追加。
-- 複合キーにより、選定する応募案が同じidea_idに属することも保証する。
ALTER TABLE ideas
    ADD CONSTRAINT fk_ideas_selected_proposal
    FOREIGN KEY (idea_id, selected_proposal_id)
    REFERENCES proposals (idea_id, proposal_id);

CREATE TABLE votes (
    vote_id     BIGINT NOT NULL AUTO_INCREMENT,
    proposal_id BIGINT NOT NULL,
    user_id     BIGINT NOT NULL,
    created_at  DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (vote_id),
    KEY ix_votes_proposal_id (proposal_id),
    KEY ix_votes_user_id (user_id),
    CONSTRAINT fk_votes_proposal FOREIGN KEY (proposal_id) REFERENCES proposals (proposal_id),
    CONSTRAINT fk_votes_user FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE creators (
    creator_id    BIGINT NOT NULL AUTO_INCREMENT,
    user_id       BIGINT NOT NULL,
    display_name  VARCHAR(100) NOT NULL,
    introduction  TEXT NULL,
    skills        TEXT NULL,
    portfolio_url VARCHAR(2048) NULL,
    created_at    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (creator_id),
    UNIQUE KEY uq_creators_user (user_id),
    CONSTRAINT fk_creators_user FOREIGN KEY (user_id) REFERENCES users (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE works (
    work_id        BIGINT NOT NULL AUTO_INCREMENT,
    idea_id        BIGINT NOT NULL,
    creator_id     BIGINT NOT NULL,
    title          VARCHAR(200) NOT NULL,
    description    TEXT NOT NULL,
    thumbnail_url  VARCHAR(2048) NULL,
    content_url    VARCHAR(2048) NOT NULL,
    work_type      VARCHAR(50) NOT NULL,
    price          DECIMAL(12, 2) NOT NULL,
    publish_status VARCHAR(50) NOT NULL,
    published_at   DATETIME(6) NULL,
    created_at     DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at     DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (work_id),
    KEY ix_works_idea_id (idea_id),
    KEY ix_works_creator_id (creator_id),
    CONSTRAINT fk_works_idea FOREIGN KEY (idea_id) REFERENCES ideas (idea_id),
    CONSTRAINT fk_works_creator FOREIGN KEY (creator_id) REFERENCES creators (creator_id),
    CONSTRAINT ck_works_price CHECK (price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE purchases (
    purchase_id  BIGINT NOT NULL AUTO_INCREMENT,
    buyer_id     BIGINT NOT NULL,
    idea_id      BIGINT NULL,
    work_id      BIGINT NULL,
    amount       DECIMAL(12, 2) NOT NULL,
    purchased_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (purchase_id),
    KEY ix_purchases_buyer_id (buyer_id),
    KEY ix_purchases_idea_id (idea_id),
    KEY ix_purchases_work_id (work_id),
    CONSTRAINT fk_purchases_buyer FOREIGN KEY (buyer_id) REFERENCES users (user_id),
    CONSTRAINT fk_purchases_idea FOREIGN KEY (idea_id) REFERENCES ideas (idea_id),
    CONSTRAINT fk_purchases_work FOREIGN KEY (work_id) REFERENCES works (work_id),
    CONSTRAINT ck_purchases_amount CHECK (amount >= 0),
    CONSTRAINT ck_purchases_one_target CHECK ((idea_id IS NULL) <> (work_id IS NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE revenues (
    revenue_id   BIGINT NOT NULL AUTO_INCREMENT,
    purchase_id  BIGINT NOT NULL,
    recipient_id BIGINT NOT NULL,
    gross_amount DECIMAL(12, 2) NOT NULL,
    fee_amount   DECIMAL(12, 2) NOT NULL,
    net_amount   DECIMAL(12, 2) NOT NULL,
    created_at   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (revenue_id),
    UNIQUE KEY uq_revenues_purchase (purchase_id),
    KEY ix_revenues_recipient_id (recipient_id),
    CONSTRAINT fk_revenues_purchase FOREIGN KEY (purchase_id) REFERENCES purchases (purchase_id),
    CONSTRAINT fk_revenues_recipient FOREIGN KEY (recipient_id) REFERENCES users (user_id),
    CONSTRAINT ck_revenues_gross CHECK (gross_amount >= 0),
    CONSTRAINT ck_revenues_fee CHECK (fee_amount >= 0),
    CONSTRAINT ck_revenues_net CHECK (net_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE subscriptions (
    subscription_id BIGINT NOT NULL AUTO_INCREMENT,
    user_id         BIGINT NOT NULL,
    plan_type       VARCHAR(50) NOT NULL,
    monthly_price   DECIMAL(12, 2) NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE NULL,
    status          VARCHAR(50) NOT NULL,
    created_at      DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at      DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (subscription_id),
    KEY ix_subscriptions_user_id (user_id),
    CONSTRAINT fk_subscriptions_user FOREIGN KEY (user_id) REFERENCES users (user_id),
    CONSTRAINT ck_subscriptions_price CHECK (monthly_price >= 0),
    CONSTRAINT ck_subscriptions_dates CHECK (end_date IS NULL OR end_date >= start_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE fan_clubs (
    fan_club_id   BIGINT NOT NULL AUTO_INCREMENT,
    creator_id    BIGINT NOT NULL,
    name          VARCHAR(200) NOT NULL,
    monthly_price DECIMAL(12, 2) NOT NULL,
    benefits      TEXT NOT NULL,
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    created_at    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (fan_club_id),
    KEY ix_fan_clubs_creator_id (creator_id),
    CONSTRAINT fk_fan_clubs_creator FOREIGN KEY (creator_id) REFERENCES creators (creator_id),
    CONSTRAINT ck_fan_clubs_price CHECK (monthly_price >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE fan_club_members (
    member_id   BIGINT NOT NULL AUTO_INCREMENT,
    fan_club_id BIGINT NOT NULL,
    user_id     BIGINT NOT NULL,
    joined_at   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    end_date    DATE NULL,
    status      VARCHAR(50) NOT NULL,
    updated_at  DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    PRIMARY KEY (member_id),
    KEY ix_fan_club_members_fan_club_id (fan_club_id),
    KEY ix_fan_club_members_user_id (user_id),
    CONSTRAINT fk_fan_club_members_club FOREIGN KEY (fan_club_id) REFERENCES fan_clubs (fan_club_id),
    CONSTRAINT fk_fan_club_members_user FOREIGN KEY (user_id) REFERENCES users (user_id),
    CONSTRAINT ck_fan_club_members_dates CHECK (end_date IS NULL OR end_date >= DATE(joined_at))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- revenues.purchase_id のUNIQUEは「1購入につき受取額は最大1件」を保証します。
-- ER図の「必ず1件」は購入処理と受取額作成を同じトランザクションで行ってください。
