// MCCMapper.swift
// Маппінг MCC-кодів (Merchant Category Code) на категорії витрат.
//
// Логіка визначення .income:
//   income НЕ є MCC-категорією — визначається виключно за знаком суми.
//   Якщо amountMinor > 0 (поповнення/переказ на рахунок) → .income.
//   Це вирішується у MonobankNormalizer після маппінгу MCC,
//   тому MCCMapper ніколи не повертає .income.
//
// Якщо MCC невідомий або не потрапляє в жодну групу → .other.

import Foundation

/// Статичний маппер MCC → SpendingCategory.
enum MCCMapper {

    // MARK: - Публічний API

    /// Визначає категорію за MCC-кодом.
    /// - Parameter mcc: Merchant Category Code (ціле число)
    /// - Returns: SpendingCategory без .income (income визначається окремо за знаком суми)
    static func category(forMCC mcc: Int) -> SpendingCategory {
        // Перевіряємо точні набори спочатку, потім діапазони
        if groceriesMCC.contains(mcc)     { return .groceries }
        if cafeMCC.contains(mcc)          { return .cafe }
        if transportMCC.contains(mcc)     { return .transport }
        if healthMCC.contains(mcc)        { return .health }
        if utilitiesMCC.contains(mcc)     { return .utilities }
        if transfersMCC.contains(mcc)     { return .transfers }
        if entertainmentMCC.contains(mcc) { return .entertainment }
        if shoppingMCC.contains(mcc)      { return .shopping }
        return .other
    }

    // MARK: - Таблиця MCC по категоріях

    // Продуктові магазини та супермаркети
    private static let groceriesMCC: Set<Int> = [
        5411, // Grocery Stores, Supermarkets
        5412, // Convenience Food Stores
        5422, // Freezer and Locker Meat Provisioners
        5441, // Candy, Nut, and Confectionery Shops
        5451, // Dairy Products Stores
        5462, // Bakeries
        5499, // Miscellaneous Food Stores – Convenience Stores and Specialty Markets
    ]

    // Кафе, ресторани, доставка їжі
    private static let cafeMCC: Set<Int> = [
        5811, // Caterers
        5812, // Eating Places and Restaurants
        5813, // Drinking Places (Bars, Taverns, Nightclubs) — ресторанний контекст
        5814, // Fast Food Restaurants
    ]

    // Транспорт, пальне, паркування
    private static let transportMCC: Set<Int> = [
        4111, // Local and Suburban Commuter Passenger Transportation
        4121, // Taxicabs and Limousines
        4131, // Bus Lines
        4789, // Transportation Services – Not Elsewhere Classified
        5541, // Service Stations (with or without Ancillary Services)
        5542, // Automated Fuel Dispensers
        7523, // Parking Lots, Parking Meters and Garages
    ]

    // Здоров'я та медицина
    private static let healthMCC: Set<Int> = [
        5912, // Drug Stores and Pharmacies
        5975, // Hearing Aids – Sales and Supplies
        5976, // Orthopedic Goods – Prosthetic Devices
        8011, // Doctors and Physicians – Not Elsewhere Classified
        8021, // Dentists and Orthodontists
        8042, // Optometrists and Ophthalmologists
        8043, // Opticians, Eyeglasses
        8062, // Hospitals
        8071, // Medical and Dental Laboratories
    ]

    // Комунальні послуги, зв'язок
    private static let utilitiesMCC: Set<Int> = [
        4814, // Telecommunication Services
        4899, // Cable, Satellite, and Other Pay Television and Radio Services
        4900, // Utilities – Electric, Gas, Heating Oil, Sanitary, Water
    ]

    // Перекази, фінансові операції
    private static let transfersMCC: Set<Int> = [
        4829, // Wire Transfers – Money Orders
        6012, // Merchandise and Services – Customer Financial Institution
        6051, // Non-Financial Institutions – Foreign Currency, Money Orders
        6536, // MoneySend Intracountry (Visa P2P)
        6538, // MoneySend Intercountry
    ]

    // Розваги, кіно, спорт
    // Примітка: 5813 (бари) свідомо залишено у cafe, а не entertainment
    private static let entertainmentMCC: Set<Int> = [
        7832, // Motion Picture Theaters
        7841, // Video Tape Rental Shops / DVD
        7922, // Theatrical Producers and Ticket Agencies
        7991, // Tourist Attractions and Exhibits
        7996, // Amusement Parks, Circuses, Carnivals
        7997, // Membership Clubs (Sports, Recreation, Athletic)
        7998, // Aquariums, Seaquariums, Dolphinariums
        7999, // Recreation Services – Not Elsewhere Classified
    ]

    // Торгівля (одяг, електроніка, товари широкого вжитку)
    // Примітка: 5912 (аптеки) → health, не shopping
    private static let shoppingMCC: Set<Int> = [
        5611, // Men's and Boys' Clothing and Accessories Stores
        5621, // Women's Ready-to-Wear Stores
        5631, // Women's Accessory and Specialty Shops
        5641, // Children's and Infants' Wear Stores
        5651, // Family Clothing Stores
        5655, // Sports and Riding Apparel Stores
        5661, // Shoe Stores
        5691, // Men's and Women's Clothing Stores
        5699, // Apparel and Accessory Stores – Miscellaneous
        5732, // Electronics Stores
        5733, // Music Stores – Musical Instruments, Pianos, and Sheet Music
        5734, // Computer and Computer Software Stores
        5944, // Jewelry Stores, Watches, Clocks, and Silverware Stores
        5945, // Hobby, Toy, and Game Shops
        5999, // Miscellaneous and Specialty Retail Stores
    ]
}
