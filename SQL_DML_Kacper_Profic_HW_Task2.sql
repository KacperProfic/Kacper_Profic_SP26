CREATE TABLE table_to_delete AS
               SELECT 'veeeeeeery_long_string' || x AS col
               FROM generate_series(1,(10^7)::int) x; -- generate_series() creates 10^7 rows of sequential numbers from 1 to 10000000 (10^7)


SELECT *, pg_size_pretty(total_bytes) AS total,
                                    pg_size_pretty(index_bytes) AS INDEX,
                                    pg_size_pretty(toast_bytes) AS toast,
                                    pg_size_pretty(table_bytes) AS TABLE
               FROM ( SELECT *, total_bytes-index_bytes-COALESCE(toast_bytes,0) AS table_bytes
                               FROM (SELECT c.oid,nspname AS table_schema,
                                                               relname AS TABLE_NAME,
                                                              c.reltuples AS row_estimate,
                                                              pg_total_relation_size(c.oid) AS total_bytes,
                                                              pg_indexes_size(c.oid) AS index_bytes,
                                                              pg_total_relation_size(reltoastrelid) AS toast_bytes
                                              FROM pg_class c
                                              LEFT JOIN pg_namespace n ON n.oid = c.relnamespace
                                              WHERE relkind = 'r'
                                              ) a
                                    ) a
               WHERE table_name LIKE '%table_to_delete%';

DELETE FROM table_to_delete
               WHERE REPLACE(col, 'veeeeeeery_long_string','')::int % 3 = 0; -- removes 1/3 of all rows

DROP table table_to_delete;

VACUUM FULL VERBOSE table_to_delete;

TRUNCATE table_to_delete;

/*
 * Space consumption after CREATE TABLE - 575 MB
 * Space consumption after DELETE - 575 MB no change
 * Space consumption after VACUUM FULL 383 MB 
 * Space consumption after TRUNCATE 8kB
 * 
 * 
 * 				DELETE vs TRUNCATE
 *  
 * Execution time: 13sec | +- 1sec
 * Disc space usage: 
 * 
 * DELETE - Space allocated by the deleted rows is still occupied and cannot be reused 
 * TRUNCATE - The space on disc is reclaimed immediately
 * 
 * Transaction behavior: 
 * 
 * DELETE - scans the table row by row, acts like a DML
 * TRUNCATE - acts like a DDL operation, it locks enitre table at once
 * 
 * ROLLBACK possibility:
 * DELETE - fully MVCC safe and can be rolled back
 * TRUNCATE - Depends on the database system, but in PostgreSQL it can be rolled back
 * 
 * QUESTIONS
 * 
 * why DELETE does not free space immediately
 * 
 * DELETE does not free space immediately beacuse it doeasn't erase the data just marks it 
 * as a deleted but the data are still there.
 * 
 * why VACUUM FULL changes table size
 * Because now system allows to overwrite the 'deleted' data. As I understand VACUM allows system to
 * overwrite the data in the same file and on the other hand VACUUM FULL copies only data not marked as
 * deleted to new file.
 * 
 * why TRUNCATE behaves differently
 * TRUNCATE works differently beacause it not scan the table. Just throw it away and creates brand
 * new file without any data.
 * 
 * how these operations affect performance and storage
 * 
 * DELETE
 * After deleting and wanting to SELECT something later the perfmormance may be dropped,
 * because of that marked as deleted rows
 * 
 * VACUM FULL
 * It cleans the DELETE mess, reclaims the storeage and have positive impact on database perfomrance
 * but when executing vacuum full, you cannot access the table
 * 
 * TRUNCATE
 * It is the best way to reset the table. Always use it when you want to delete everything from the table
 * 
 * 
*/
