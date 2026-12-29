-- +goose Up
-- A single account could fill the shared database with label photos and stop everyone from signing in.
-- Same functions and grants (CREATE OR REPLACE), now with limits checked under the account lock they already take:
-- 20 submissions waiting for review and 40 MB of kept photos per account, whatever their review status.
-- Repeating an operation already saved does not reach these functions. No row is changed or removed.
-- +goose StatementBegin
CREATE OR REPLACE FUNCTION trainforge_v1.food_contribution_save(target_user uuid,target_family uuid,access_digest bytea,
 target_id uuid,op_id uuid,body_hash bytea,food_body jsonb,consent_body jsonb)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $body$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM trainforge_v1.users u JOIN trainforge_v1.auth_families f ON f.user_id=u.id
 JOIN trainforge_v1.access_tokens a ON a.family_id=f.id WHERE u.id=target_user AND f.id=target_family
 AND a.token_hash=access_digest AND a.expires_at>clock_timestamp() AND f.revoked_at IS NULL
 FOR UPDATE OF u FOR SHARE OF f) THEN RAISE EXCEPTION USING ERRCODE='TFA01',MESSAGE='live session required'; END IF;
 IF (SELECT count(*) FROM trainforge_v1.food_contributions WHERE user_id=target_user AND status='submitted')>=20 THEN
  RAISE EXCEPTION USING ERRCODE='TFC01',MESSAGE='contribution limit'; END IF;
 INSERT INTO trainforge_v1.food_contributions(id,user_id,operation_id,request_hash,food,consent)
 VALUES(target_id,target_user,op_id,body_hash,food_body,consent_body);
END;
$body$;
-- +goose StatementEnd

-- +goose StatementBegin
CREATE OR REPLACE FUNCTION trainforge_v1.food_contribution_attach(target_user uuid,target_family uuid,access_digest bytea,
 target_id uuid,media_id uuid,content_hash bytea,content_bytes bytea,pixel_width integer,pixel_height integer)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $body$
DECLARE current_status text;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM trainforge_v1.users u JOIN trainforge_v1.auth_families f ON f.user_id=u.id
 JOIN trainforge_v1.access_tokens a ON a.family_id=f.id WHERE u.id=target_user AND f.id=target_family
 AND a.token_hash=access_digest AND a.expires_at>clock_timestamp() AND f.revoked_at IS NULL
 FOR UPDATE OF u FOR SHARE OF f) THEN RAISE EXCEPTION USING ERRCODE='TFA01',MESSAGE='live session required'; END IF;
 SELECT status INTO current_status FROM trainforge_v1.food_contributions WHERE id=target_id AND user_id=target_user FOR UPDATE;
 IF current_status IS NULL THEN RAISE EXCEPTION USING ERRCODE='TFM01',MESSAGE='contribution unavailable'; END IF;
 IF current_status<>'submitted' THEN RAISE EXCEPTION USING ERRCODE='TFC01',MESSAGE='already reviewed'; END IF;
 IF EXISTS(SELECT 1 FROM trainforge_v1.food_contribution_media WHERE contribution_id=target_id AND sha256=content_hash) THEN RETURN; END IF;
 IF (SELECT count(*) FROM trainforge_v1.food_contribution_media WHERE contribution_id=target_id)>=2 THEN
  RAISE EXCEPTION USING ERRCODE='TFC01',MESSAGE='media limit'; END IF;
 IF (SELECT coalesce(sum(octet_length(content)),0) FROM trainforge_v1.food_contribution_media WHERE user_id=target_user)
  +octet_length(content_bytes)>41943040 THEN
  RAISE EXCEPTION USING ERRCODE='TFC01',MESSAGE='media storage limit'; END IF;
 INSERT INTO trainforge_v1.food_contribution_media(id,contribution_id,user_id,sha256,media_type,content,width,height)
 VALUES(media_id,target_id,target_user,content_hash,'image/jpeg',content_bytes,pixel_width,pixel_height);
END;
$body$;
-- +goose StatementEnd
-- No Down: recovery is restore into a separate database.
