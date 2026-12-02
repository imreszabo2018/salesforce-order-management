public with sharing class OrderProductController {

    public class ProductOption {
        @AuraEnabled public Id pricebookEntryId { get; set; }
        @AuraEnabled public String productName { get; set; }
        @AuraEnabled public String productCode { get; set; }
        @AuraEnabled public Decimal unitPrice { get; set; }
    }

    public class OrderItemSummary {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String productName { get; set; }
        @AuraEnabled public Decimal unitPrice { get; set; }
        @AuraEnabled public Decimal quantity { get; set; }
        @AuraEnabled public Decimal totalPrice { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static List<ProductOption> getAvailableProducts(
            Id orderId,
            String searchTerm,
            Integer pageSize,
            Integer offsetSize
    ) {
        if (orderId == null) {
            throw new AuraHandledException('Order ID is required.');
        }

        Order orderRecord = [
                SELECT Id, Pricebook2Id
                FROM Order
                WHERE Id = :orderId
                LIMIT 1
        ];

        if (orderRecord.Pricebook2Id == null) {
            throw new AuraHandledException('The Order has no Price Book.');
        }

        Integer safePageSize = pageSize == null ? 50 : pageSize;
        Integer safeOffset = offsetSize == null ? 0 : offsetSize;

        if (safePageSize < 1) {
            safePageSize = 50;
        }
        if (safePageSize > 100) {
            safePageSize = 100;
        }
        if (safeOffset < 0) {
            safeOffset = 0;
        }

        String searchPattern = String.isBlank(searchTerm)
                ? '%'
                : '%' + searchTerm.trim() + '%';

        List<PricebookEntry> entries = [
                SELECT Id, UnitPrice, Product2.Name, Product2.ProductCode
                FROM PricebookEntry
                WHERE Pricebook2Id = :orderRecord.Pricebook2Id
                AND IsActive = true
                AND Product2.IsActive = true
                AND Product2.Name LIKE :searchPattern
                ORDER BY Product2.Name
                LIMIT :safePageSize
                OFFSET :safeOffset
        ];

        List<ProductOption> products = new List<ProductOption>();

        for (PricebookEntry entry : entries) {
            ProductOption product = new ProductOption();
            product.pricebookEntryId = entry.Id;
            product.productName = entry.Product2.Name;
            product.productCode = entry.Product2.ProductCode;
            product.unitPrice = entry.UnitPrice;
            products.add(product);
        }

        return products;
    }

    @AuraEnabled(cacheable=true)
    public static List<OrderItemSummary> getOrderItems(Id orderId) {
        List<OrderItem> items = [
                SELECT Id, PricebookEntry.Product2.Name,
                        UnitPrice, Quantity, TotalPrice
                FROM OrderItem
                WHERE OrderId = :orderId
                ORDER BY CreatedDate
        ];

        List<OrderItemSummary> results = new List<OrderItemSummary>();

        for (OrderItem item : items) {
            OrderItemSummary summary = new OrderItemSummary();
            summary.id = item.Id;
            summary.productName = item.PricebookEntry.Product2.Name;
            summary.unitPrice = item.UnitPrice;
            summary.quantity = item.Quantity;
            summary.totalPrice = item.TotalPrice;
            results.add(summary);
        }

        return results;
    }

    @AuraEnabled
    public static OrderItemSummary addProduct(
            Id orderId,
            Id pricebookEntryId
    ) {
        if (orderId == null || pricebookEntryId == null) {
            throw new AuraHandledException('Order and product are required.');
        }

        List<Order> orders = [
                SELECT Id, Status, Pricebook2Id
                FROM Order
                WHERE Id = :orderId
                LIMIT 1
                FOR UPDATE
        ];

        if (orders.isEmpty()) {
            throw new AuraHandledException('Order not found.');
        }

        Order orderRecord = orders[0];

        if (orderRecord.Status == 'Activated') {
            throw new AuraHandledException(
                    'Products cannot be added to an activated Order.'
            );
        }

        List<PricebookEntry> entries = [
                SELECT Id, UnitPrice
                FROM PricebookEntry
                WHERE Id = :pricebookEntryId
                AND Pricebook2Id = :orderRecord.Pricebook2Id
                AND IsActive = true
                AND Product2.IsActive = true
                LIMIT 1
        ];

        if (entries.isEmpty()) {
            throw new AuraHandledException(
                    'The selected product is not available in this Order Price Book.'
            );
        }

        List<OrderItem> existingItems = [
                SELECT Id, Quantity
                FROM OrderItem
                WHERE OrderId = :orderId
                AND PricebookEntryId = :pricebookEntryId
                LIMIT 1
        ];

        if (!existingItems.isEmpty()) {
            OrderItem existingItem = existingItems[0];
            existingItem.Quantity += 1;
            update existingItem;
        } else {
            OrderItem newItem = new OrderItem(
                    OrderId = orderId,
                    PricebookEntryId = pricebookEntryId,
                    Quantity = 1,
                    UnitPrice = entries[0].UnitPrice
            );
            insert newItem;
        }

        OrderItem updatedItem = [
                SELECT Id, PricebookEntry.Product2.Name,
                        UnitPrice, Quantity, TotalPrice
                FROM OrderItem
                WHERE OrderId = :orderId
                AND PricebookEntryId = :pricebookEntryId
                LIMIT 1
        ];

        OrderItemSummary result = new OrderItemSummary();
        result.id = updatedItem.Id;
        result.productName = updatedItem.PricebookEntry.Product2.Name;
        result.unitPrice = updatedItem.UnitPrice;
        result.quantity = updatedItem.Quantity;
        result.totalPrice = updatedItem.TotalPrice;

        return result;
    }
}