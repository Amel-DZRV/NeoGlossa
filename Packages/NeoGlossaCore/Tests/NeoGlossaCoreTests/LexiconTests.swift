import Foundation
import SQLite3
import Testing
@testable import NeoGlossaCore

/// A throwaway lexicon with the shipped table layout, two verbs and nothing else.
private func makeLexiconFile() throws -> String {
    let path = NSTemporaryDirectory() + "lexicon-\(UUID().uuidString).sqlite"
    var db: OpaquePointer?
    #expect(sqlite3_open(path, &db) == SQLITE_OK)
    defer { sqlite3_close(db) }
    let sql = """
        CREATE TABLE lexeme (id INTEGER PRIMARY KEY, lemma TEXT NOT NULL, word TEXT NOT NULL,
            pos TEXT NOT NULL, cefr TEXT NOT NULL, glosses TEXT NOT NULL,
            exampleDE TEXT NOT NULL, exampleEN TEXT NOT NULL);
        CREATE TABLE noun_data (lexemeId INTEGER PRIMARY KEY, gender TEXT, plural TEXT, pluralOnly INTEGER);
        CREATE TABLE verb_data (lexemeId INTEGER PRIMARY KEY, partizipII TEXT NOT NULL,
            auxiliary TEXT NOT NULL, praeteritum3sg TEXT, isSeparable INTEGER NOT NULL DEFAULT 0,
            isIrregular INTEGER NOT NULL DEFAULT 0);
        CREATE TABLE prep_data (lexemeId INTEGER PRIMARY KEY, governedCase TEXT);
        INSERT INTO lexeme VALUES (1, 'anrufen', 'anrufen', 'verb', 'A1', '["call"]', 'x', 'y');
        INSERT INTO lexeme VALUES (2, 'sehen', 'sehen', 'verb', 'A1', '["see"]', 'x', 'y');
        INSERT INTO lexeme VALUES (3, 'machen', 'machen', 'verb', 'A1', '["make"]', 'x', 'y');
        INSERT INTO verb_data VALUES (1, 'angerufen', 'haben', 'rief an', 1, 1);
        INSERT INTO verb_data VALUES (2, 'gesehen', 'haben', 'sah', 0, 1);
        INSERT INTO verb_data VALUES (3, 'gemacht', 'haben', NULL, 0, 1);
        """
    #expect(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK)
    return path
}

@Suite struct LexiconTests {
    @Test func readsPraeteritumAndSeparableFlag() throws {
        let path = try makeLexiconFile()
        defer { try? FileManager.default.removeItem(atPath: path) }
        let lexicon = try Lexicon(path: path)

        let anrufen = try #require(try lexicon.lexeme(id: 1))
        #expect(anrufen.praeteritum3sg == "rief an")
        #expect(anrufen.isSeparable)

        let sehen = try #require(try lexicon.lexeme(id: 2))
        #expect(sehen.praeteritum3sg == "sah")
        #expect(!sehen.isSeparable)

        let machen = try #require(try lexicon.lexeme(id: 3))
        #expect(machen.praeteritum3sg == nil)
        #expect(!machen.isSeparable)
    }

    @Test func nounsHaveNoVerbFields() throws {
        let path = try makeLexiconFile()
        defer { try? FileManager.default.removeItem(atPath: path) }
        // A noun joins no verb_data row.
        var db: OpaquePointer?
        #expect(sqlite3_open(path, &db) == SQLITE_OK)
        sqlite3_exec(db, """
            INSERT INTO lexeme VALUES (4, 'der Termin', 'Termin', 'noun', 'A1', '["appointment"]', 'x', 'y');
            INSERT INTO noun_data VALUES (4, 'der', 'Termine', 0);
            """, nil, nil, nil)
        sqlite3_close(db)

        let noun = try #require(try Lexicon(path: path).lexeme(id: 4))
        #expect(noun.praeteritum3sg == nil)
        #expect(!noun.isSeparable)
        #expect(noun.gender == "der")
    }
}
