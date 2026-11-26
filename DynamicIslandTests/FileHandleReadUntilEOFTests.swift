import Darwin
import XCTest
@testable import Atoll

final class FileHandleReadUntilEOFTests: XCTestCase {
    func test_delivers_data_then_clears_handler_at_eof() throws {
        let pipe = Pipe()
        let received = expectation(description: "data delivered")
        var chunks = Data()
        let lock = NSLock()

        pipe.fileHandleForReading.readChunksUntilEOF { data in
            lock.lock(); chunks.append(data); lock.unlock()
            received.fulfill()
        }

        pipe.fileHandleForWriting.write(Data("hello".utf8))
        wait(for: [received], timeout: 2)
        try pipe.fileHandleForWriting.close()

        let cleared = expectation(description: "handler cleared at EOF")
        DispatchQueue.global().async {
            let deadline = Date().addingTimeInterval(2)
            while Date() < deadline {
                if pipe.fileHandleForReading.readabilityHandler == nil { cleared.fulfill(); return }
                usleep(10_000)
            }
        }
        wait(for: [cleared], timeout: 3)
        lock.lock(); defer { lock.unlock() }
        XCTAssertEqual(String(decoding: chunks, as: UTF8.self), "hello")
    }

    /// Regression for upstream #891: an EOF-ignoring handler burns a full core.
    func test_closed_writer_does_not_spin_cpu() throws {
        let pipe = Pipe()
        pipe.fileHandleForReading.readChunksUntilEOF { _ in }
        try pipe.fileHandleForWriting.close()

        let before = Self.processCPUSeconds()
        Thread.sleep(forTimeInterval: 1.0)
        let used = Self.processCPUSeconds() - before

        XCTAssertLessThan(used, 0.3, "process used \(used)s CPU in 1s after EOF")
    }

    private static func processCPUSeconds() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func seconds(_ t: timeval) -> Double { Double(t.tv_sec) + Double(t.tv_usec) / 1_000_000 }
        return seconds(usage.ru_utime) + seconds(usage.ru_stime)
    }
}
