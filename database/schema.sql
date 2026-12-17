-- 中药影像库 · 数据库结构（WorkBuddy 云服务 / PostgreSQL）
-- 在 WorkBuddy 云服务控制台的「数据库」中执行本脚本。

-- ==================== 1. 药材主表 ====================
CREATE TABLE materials (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id TEXT NOT NULL DEFAULT auth.uid(),
  owner_name TEXT,
  name TEXT NOT NULL,
  alias TEXT,
  pinyin TEXT,
  latin_name TEXT,
  family TEXT,
  genus TEXT,
  category_id TEXT,
  nature TEXT,
  flavor JSONB NOT NULL DEFAULT '[]'::jsonb,
  meridian JSONB NOT NULL DEFAULT '[]'::jsonb,
  efficacy TEXT,
  indications TEXT,
  origin TEXT,
  collection_time TEXT,
  processing TEXT,
  description TEXT,
  tag_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
  images JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==================== 2. 分类树 / 标签 ====================
CREATE TABLE categories (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id BIGINT
);

CREATE TABLE tags (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name TEXT NOT NULL,
  color TEXT
);

-- ==================== 3. 管理员 ====================
CREATE TABLE admins (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==================== 4. 访客投稿（需审核） ====================
CREATE TABLE submissions (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  submitter TEXT,
  name TEXT NOT NULL,
  alias TEXT,
  pinyin TEXT,
  latin_name TEXT,
  family TEXT,
  genus TEXT,
  category_id TEXT,
  nature TEXT,
  flavor JSONB NOT NULL DEFAULT '[]'::jsonb,
  meridian JSONB NOT NULL DEFAULT '[]'::jsonb,
  efficacy TEXT,
  indications TEXT,
  origin TEXT,
  collection_time TEXT,
  processing TEXT,
  description TEXT,
  tag_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
  images JSONB NOT NULL DEFAULT '[]'::jsonb,
  status TEXT NOT NULL DEFAULT 'pending',
  reviewer_note TEXT,
  reviewed_by TEXT,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==================== 5. 行级安全（RLS） ====================
ALTER TABLE materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE submissions ENABLE ROW LEVEL SECURITY;

-- 授权
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE materials TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE categories TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE tags TO authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE admins TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE submissions TO authenticated;
GRANT SELECT ON TABLE materials TO anon;
GRANT SELECT ON TABLE categories TO anon;
GRANT SELECT ON TABLE tags TO anon;
GRANT INSERT ON TABLE submissions TO anon;
GRANT USAGE, SELECT ON SEQUENCE submissions_id_seq TO anon, authenticated;

-- 药材：所有人可读；登录用户只能增改删自己的条目
CREATE POLICY materials_select_all ON materials FOR SELECT TO authenticated USING (true);
CREATE POLICY materials_select_anon ON materials FOR SELECT TO anon USING (true);
CREATE POLICY materials_insert_own ON materials FOR INSERT TO authenticated WITH CHECK (owner_id = auth.uid());
CREATE POLICY materials_update_own ON materials FOR UPDATE TO authenticated USING (owner_id = auth.uid()) WITH CHECK (owner_id = auth.uid());
CREATE POLICY materials_delete_own ON materials FOR DELETE TO authenticated USING (owner_id = auth.uid());

-- 分类 / 标签：所有人可读，仅管理员可写
CREATE POLICY categories_select_all ON categories FOR SELECT TO authenticated USING (true);
CREATE POLICY categories_select_anon ON categories FOR SELECT TO anon USING (true);
CREATE POLICY tags_select_all ON tags FOR SELECT TO authenticated USING (true);
CREATE POLICY tags_select_anon ON tags FOR SELECT TO anon USING (true);

CREATE POLICY admins_select ON admins FOR SELECT TO authenticated USING (true);
CREATE POLICY admins_insert_admin ON admins FOR INSERT TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY admins_delete_admin ON admins FOR DELETE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));

CREATE POLICY categories_insert_admin ON categories FOR INSERT TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY categories_update_admin ON categories FOR UPDATE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY categories_delete_admin ON categories FOR DELETE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY tags_insert_admin ON tags FOR INSERT TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY tags_update_admin ON tags FOR UPDATE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY tags_delete_admin ON tags FOR DELETE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));

-- 投稿：访客只能插入 pending 记录；读写审核仅管理员
CREATE POLICY submissions_insert_public ON submissions FOR INSERT TO anon, authenticated WITH CHECK (status = 'pending');
CREATE POLICY submissions_select_admin ON submissions FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY submissions_update_admin ON submissions FOR UPDATE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid())) WITH CHECK (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));
CREATE POLICY submissions_delete_admin ON submissions FOR DELETE TO authenticated USING (EXISTS (SELECT 1 FROM admins WHERE user_id = auth.uid()));

-- 首位登录用户自动成为管理员
CREATE FUNCTION claim_first_admin() RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM admins) THEN
    INSERT INTO admins (user_id) VALUES (auth.uid());
  END IF;
END; $$;
REVOKE EXECUTE ON FUNCTION claim_first_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION claim_first_admin() TO authenticated;

-- ==================== 6. 初始数据 ====================
INSERT INTO categories (id, name, parent_id) OVERRIDING SYSTEM VALUE VALUES
  (1,'植物药',NULL),(2,'根及根茎类',1),(3,'果实种子类',1),(4,'花类',1),
  (5,'皮类',1),(6,'菌类',NULL),(7,'动物类',NULL),(8,'矿物类',NULL),(9,'全草类',1);

INSERT INTO tags (id, name, color) OVERRIDING SYSTEM VALUE VALUES
  (1,'补血药','#b0412e'),(2,'补气药','#3d8a6a'),(3,'清热药','#3a6ea5'),
  (4,'活血化瘀药','#8a5aa5'),(5,'利水渗湿药','#2e8a8a'),(6,'道地药材','#b9822b'),
  (7,'常用药材','#5f7f3d'),(8,'化痰止咳','#c06a3a'),(9,'补阴药','#4a7ba5'),
  (10,'平肝息风药','#7a5aa5'),(11,'止血药','#a53a3a'),(12,'补阳药','#c06a3a'),
  (13,'收涩药','#5a7a4a'),(14,'解表药','#2e8a8a');

-- ==================== 7. 演示药材（可选） ====================
-- 27 味示例药材的 INSERT 语句较长，已从开源版本省略。
-- 可通过应用内「上传影像」逐条录入，或参考 README 自行导入。
