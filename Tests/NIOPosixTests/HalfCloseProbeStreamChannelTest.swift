// Probe only (never in the pull request). The class names match the probe workflow's "StreamChannelTest" filter.
import NIOCore
import XCTest

@testable import NIOPosix

#if os(Windows)
import WinSDK

// Runs every SocketChannelTest test under a name the filter selects.
final class SocketSuiteStreamChannelTest: SocketChannelTest {
    override func testAsyncSetOption() throws { try super.testAsyncSetOption() }
    override func testStreamWritesSurviveSocketBackpressure() throws { try super.testStreamWritesSurviveSocketBackpressure() }
    override func testReadThatExactlyFillsTheBufferSurvivesReadBackpressure() throws { try super.testReadThatExactlyFillsTheBufferSurvivesReadBackpressure() }
    override func testReadFailsWithConnectionResetWhenPeerResets() throws { try super.testReadFailsWithConnectionResetWhenPeerResets() }
    override func testRemoteHalfClosureLeavesOutputOpen() throws { try super.testRemoteHalfClosureLeavesOutputOpen() }
    override func testIdleHalfClosedChannelDoesNotKeepWakingTheEventLoop() throws { try super.testIdleHalfClosedChannelDoesNotKeepWakingTheEventLoop() }
    override func testDelayedConnectSetsUpRemotePeerAddress() throws { try super.testDelayedConnectSetsUpRemotePeerAddress() }
    override func testAcceptFailsWithECONNABORTED() throws { try super.testAcceptFailsWithECONNABORTED() }
    override func testAcceptFailsWithEMFILE() throws { try super.testAcceptFailsWithEMFILE() }
    override func testAcceptFailsWithENFILE() throws { try super.testAcceptFailsWithENFILE() }
    override func testAcceptFailsWithENOBUFS() throws { try super.testAcceptFailsWithENOBUFS() }
    override func testAcceptFailsWithENOMEM() throws { try super.testAcceptFailsWithENOMEM() }
    override func testAcceptFailsWithEFAULT() throws { try super.testAcceptFailsWithEFAULT() }
    override func testSetGetOptionClosedServerSocketChannel() throws { try super.testSetGetOptionClosedServerSocketChannel() }
    override func testConnect() throws { try super.testConnect() }
    override func testWriteServerSocketChannel() throws { try super.testWriteServerSocketChannel() }
    override func testWriteAndFlushServerSocketChannel() throws { try super.testWriteAndFlushServerSocketChannel() }
    override func testConnectServerSocketChannel() throws { try super.testConnectServerSocketChannel() }
    override func testCloseDuringWriteFailure() throws { try super.testCloseDuringWriteFailure() }
    override func testWithConfiguredStreamSocket() throws { try super.testWithConfiguredStreamSocket() }
    override func testWithConfiguredDatagramSocket() throws { try super.testWithConfiguredDatagramSocket() }
    override func testPendingConnectNotificationOrder() throws { try super.testPendingConnectNotificationOrder() }
    override func testLocalAndRemoteAddressNotNilInChannelInactiveAndHandlerRemoved() throws { try super.testLocalAndRemoteAddressNotNilInChannelInactiveAndHandlerRemoved() }
    override func testSocketFlagNONBLOCKWorks() throws { try super.testSocketFlagNONBLOCKWorks() }
    override func testInstantTCPConnectionResetThrowsError() throws { try super.testInstantTCPConnectionResetThrowsError() }
    override func testUnprocessedOutboundUserEventFailsOnServerSocketChannel() throws { try super.testUnprocessedOutboundUserEventFailsOnServerSocketChannel() }
    override func testUnprocessedOutboundUserEventFailsOnSocketChannel() throws { try super.testUnprocessedOutboundUserEventFailsOnSocketChannel() }
    override func testSetSockOptDoesNotOverrideExistingFlags() throws { try super.testSetSockOptDoesNotOverrideExistingFlags() }
    override func testServerChannelDoesNotBreakIfAcceptingFailsWithEINVAL() throws { try super.testServerChannelDoesNotBreakIfAcceptingFailsWithEINVAL() }
    override func testWeAreInterestedInReadEOFWhenChannelIsConnectedOnTheServerSide() throws { try super.testWeAreInterestedInReadEOFWhenChannelIsConnectedOnTheServerSide() }
    override func testWeAreInterestedInReadEOFWhenChannelIsConnectedOnTheClientSide() throws { try super.testWeAreInterestedInReadEOFWhenChannelIsConnectedOnTheClientSide() }
    override func testServerClosesTheConnectionImmediately() throws { try super.testServerClosesTheConnectionImmediately() }
    override func testSimpleMPTCP() throws { try super.testSimpleMPTCP() }
    override func testBaseSocketChannelWithUnderlyingTransport() throws { try super.testBaseSocketChannelWithUnderlyingTransport() }
}

final class HalfCloseProbeStreamChannelTest: XCTestCase {
    private func connectedPair() throws -> (Socket, Socket, ServerSocket) {
        let server = try ServerSocket.bootstrap(protocolFamily: .inet, host: "127.0.0.1", port: 0)
        let client = try Socket(protocolFamily: .inet, type: .stream, protocolSubtype: .default)
        _ = try client.connect(to: server.localAddress())
        let accepted = try server.accept()!
        return (client, accepted, server)
    }

    private func poll(_ label: String, _ s: Socket) throws {
        for (name, events) in [("0", Int16(0)), ("RD", Int16(WinSDK.POLLRDNORM)), ("WR", Int16(WinSDK.POLLWRNORM))] {
            let line = try s.withUnsafeHandle { h -> String in
                var p = pollfd(fd: UInt64(h), events: events, revents: 0)
                let r = WSAPoll(&p, 1, 100)
                let v = Int32(p.revents)
                var names: [String] = []
                if v & WinSDK.POLLRDNORM != 0 { names.append("RDNORM") }
                if v & WinSDK.POLLWRNORM != 0 { names.append("WRNORM") }
                if v & WinSDK.POLLHUP != 0 { names.append("HUP") }
                if v & WinSDK.POLLERR != 0 { names.append("ERR") }
                if v & WinSDK.POLLNVAL != 0 { names.append("NVAL") }
                return "result \(r) revents [\(names.joined(separator: " "))]"
            }
            print("PROBE \(label) | events=\(name) | \(line)")
        }
    }

    private func recvOne(_ s: Socket) throws -> String {
        try s.withUnsafeHandle { h in
            var b: CChar = 0
            let r = WinSDK.recv(h, &b, 1, 0)
            return r == SOCKET_ERROR ? "error \(WSAGetLastError())" : "\(r)"
        }
    }

    func testReventsAfterFinAndReset() throws {
        let (client, accepted, server) = try self.connectedPair()
        defer {
            try? accepted.close()
            try? server.close()
        }
        try self.poll("open", accepted)
        try client.withUnsafeHandle { h in _ = WinSDK.shutdown(h, SD_SEND) }
        Thread.sleep(forTimeInterval: 0.2)
        try self.poll("after FIN, unread", accepted)
        print("PROBE recv after FIN: \(try self.recvOne(accepted))")
        try self.poll("after FIN, EOF read", accepted)
        // Now an abortive close of the same peer.
        try client.withUnsafeHandle { h in
            var l = LINGER(l_onoff: 1, l_linger: 0)
            withUnsafePointer(to: &l) {
                $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout<LINGER>.size) {
                    _ = WinSDK.setsockopt(h, SOL_SOCKET, SO_LINGER, $0, CInt(MemoryLayout<LINGER>.size))
                }
            }
        }
        try client.close()
        Thread.sleep(forTimeInterval: 0.2)
        try self.poll("FIN, EOF read, then RST", accepted)
        print("PROBE recv after RST: \(try self.recvOne(accepted))")
    }

    func testReventsAfterResetOnly() throws {
        let (client, accepted, server) = try self.connectedPair()
        defer {
            try? accepted.close()
            try? server.close()
        }
        try client.withUnsafeHandle { h in
            var l = LINGER(l_onoff: 1, l_linger: 0)
            withUnsafePointer(to: &l) {
                $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout<LINGER>.size) {
                    _ = WinSDK.setsockopt(h, SOL_SOCKET, SO_LINGER, $0, CInt(MemoryLayout<LINGER>.size))
                }
            }
        }
        try client.close()
        Thread.sleep(forTimeInterval: 0.2)
        try self.poll("RST only", accepted)
    }
}
#endif
