// MCCMapperTests.swift
// Тести MCC → SpendingCategory маппінгу.
// Репрезентативні коди кожної категорії + граничні випадки.

import Testing
@testable import FinanceApp

@Suite("MCCMapper category mapping")
struct MCCMapperTests {

    // MARK: - Groceries

    @Test("MCC 5411 (Grocery Stores) → .groceries")
    func groceries5411() {
        #expect(MCCMapper.category(forMCC: 5411) == .groceries)
    }

    @Test("MCC 5412 (Convenience Food) → .groceries")
    func groceries5412() {
        #expect(MCCMapper.category(forMCC: 5412) == .groceries)
    }

    @Test("MCC 5462 (Bakeries) → .groceries")
    func groceries5462() {
        #expect(MCCMapper.category(forMCC: 5462) == .groceries)
    }

    @Test("MCC 5499 (Misc Food) → .groceries")
    func groceries5499() {
        #expect(MCCMapper.category(forMCC: 5499) == .groceries)
    }

    // MARK: - Cafe

    @Test("MCC 5812 (Restaurants) → .cafe")
    func cafe5812() {
        #expect(MCCMapper.category(forMCC: 5812) == .cafe)
    }

    @Test("MCC 5814 (Fast Food) → .cafe")
    func cafe5814() {
        #expect(MCCMapper.category(forMCC: 5814) == .cafe)
    }

    @Test("MCC 5811 (Caterers) → .cafe")
    func cafe5811() {
        #expect(MCCMapper.category(forMCC: 5811) == .cafe)
    }

    @Test("MCC 5813 (Bars) → .cafe (not entertainment)")
    func bars5813() {
        #expect(MCCMapper.category(forMCC: 5813) == .cafe)
    }

    // MARK: - Transport

    @Test("MCC 4111 (Metro/Bus) → .transport")
    func transport4111() {
        #expect(MCCMapper.category(forMCC: 4111) == .transport)
    }

    @Test("MCC 4121 (Taxicabs) → .transport")
    func transport4121() {
        #expect(MCCMapper.category(forMCC: 4121) == .transport)
    }

    @Test("MCC 5541 (Service Stations) → .transport")
    func transport5541() {
        #expect(MCCMapper.category(forMCC: 5541) == .transport)
    }

    @Test("MCC 7523 (Parking) → .transport")
    func transport7523() {
        #expect(MCCMapper.category(forMCC: 7523) == .transport)
    }

    // MARK: - Health

    @Test("MCC 5912 (Pharmacy) → .health")
    func health5912() {
        #expect(MCCMapper.category(forMCC: 5912) == .health)
    }

    @Test("MCC 8011 (Doctors) → .health")
    func health8011() {
        #expect(MCCMapper.category(forMCC: 8011) == .health)
    }

    @Test("MCC 8062 (Hospitals) → .health")
    func health8062() {
        #expect(MCCMapper.category(forMCC: 8062) == .health)
    }

    // MARK: - Utilities

    @Test("MCC 4814 (Telecom) → .utilities")
    func utilities4814() {
        #expect(MCCMapper.category(forMCC: 4814) == .utilities)
    }

    @Test("MCC 4900 (Electric/Gas) → .utilities")
    func utilities4900() {
        #expect(MCCMapper.category(forMCC: 4900) == .utilities)
    }

    // MARK: - Transfers

    @Test("MCC 6536 (Visa P2P) → .transfers")
    func transfers6536() {
        #expect(MCCMapper.category(forMCC: 6536) == .transfers)
    }

    @Test("MCC 4829 (Wire Transfers) → .transfers")
    func transfers4829() {
        #expect(MCCMapper.category(forMCC: 4829) == .transfers)
    }

    // MARK: - Entertainment

    @Test("MCC 7832 (Movie Theaters) → .entertainment")
    func entertainment7832() {
        #expect(MCCMapper.category(forMCC: 7832) == .entertainment)
    }

    @Test("MCC 7997 (Clubs/Sports) → .entertainment")
    func entertainment7997() {
        #expect(MCCMapper.category(forMCC: 7997) == .entertainment)
    }

    // MARK: - Shopping

    @Test("MCC 5651 (Family Clothing) → .shopping")
    func shopping5651() {
        #expect(MCCMapper.category(forMCC: 5651) == .shopping)
    }

    @Test("MCC 5732 (Electronics) → .shopping")
    func shopping5732() {
        #expect(MCCMapper.category(forMCC: 5732) == .shopping)
    }

    @Test("MCC 5999 (Misc Retail) → .shopping")
    func shopping5999() {
        #expect(MCCMapper.category(forMCC: 5999) == .shopping)
    }

    // MARK: - Unknown / boundary

    @Test("Unknown MCC 9999 → .other")
    func unknown9999() {
        #expect(MCCMapper.category(forMCC: 9999) == .other)
    }

    @Test("MCC 0 → .other (no mapping for zero)")
    func mccZero() {
        #expect(MCCMapper.category(forMCC: 0) == .other)
    }

    @Test("MCC -1 → .other (negative is unknown)")
    func mccNegative() {
        #expect(MCCMapper.category(forMCC: -1) == .other)
    }

    @Test("MCC 1 → .other (below any defined range)")
    func mccOne() {
        #expect(MCCMapper.category(forMCC: 1) == .other)
    }

    @Test("MCCMapper never returns .income")
    func neverIncome() {
        // Exhaustive sample — income must come from normalizer, not MCCMapper
        let sampleMCCs = [0, 1, 5411, 5812, 4111, 5912, 4900, 6536, 7832, 5651, 9999]
        for mcc in sampleMCCs {
            #expect(MCCMapper.category(forMCC: mcc) != .income, "MCC \(mcc) should not produce .income")
        }
    }
}
