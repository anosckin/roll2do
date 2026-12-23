import Foundation

/// A model that can be filtered and sorted. It lists the fields that are allowed,
/// so a typo is a compile error instead of a crash when the query runs.
protocol Queryable: Sendable {
    associatedtype Field: Sendable
}

/// Storage-agnostic query. Each `LocalDataSource` translates this into its
/// native filter form (NSPredicate, Realm query, SQL WHERE, ...). Conditions
/// in the array are AND-ed; use `.or` and `.and` for nested groups.
struct Query<T: Queryable>: Sendable {
    let conditions: [QueryCondition<T>]

    init(_ conditions: [QueryCondition<T>] = []) {
        self.conditions = conditions
    }
}

enum QueryCondition<T: Queryable>: Sendable {
    case equal(field: T.Field, value: QueryValue)
    case notEqual(field: T.Field, value: QueryValue)
    case equalIgnoringCase(field: T.Field, value: String)
    indirect case and([QueryCondition])
    indirect case or([QueryCondition])
}

enum QueryValue: Sendable {
    case string(String)
    case uuid(UUID)
    case bool(Bool)
    /// The field was never set.
    case missing
}
