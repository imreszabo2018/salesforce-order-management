# Salesforce Order Management

A Salesforce Order Management application built with Lightning Web Components (LWC) and Apex. The application allows users to manage order products, review order details, and confirm orders through an external HTTP integration.

## Features

### Order Management
- Custom Order record page built with Lightning Web Components.
- Displays available products from the Order's Price Book.
- Shows product names and list prices.
- Prevents duplicate product entries in the available products list.
- Supports adding products to an order.
- Automatically increases the quantity when a product is added more than once.
- Displays order products with unit price, quantity, and total price.
- Refreshes the product list after changes without requiring a page reload.

### Order Confirmation
- Sends order information to an external system using an HTTP POST request.
- Transmits order and product information as JSON.
- Handles successful responses, HTTP errors, and callout exceptions.
- Updates the Order status to `Activated` after successful confirmation.
- Updates the related Order Items' `Activation_Status__c` field to `Activated`.
- Prevents further product additions and repeated confirmation after activation.

## Technology Stack

- Salesforce Platform
- Apex
- Lightning Web Components (LWC)
- JavaScript
- HTML
- Salesforce Lightning Data Service
- Salesforce CLI
- Jest / `@salesforce/sfdx-lwc-jest`

## Project Structure

```text
force-app/
└── main/
    └── default/
        ├── classes/
        │   ├── OrderProductController.cls
        │   ├── OrderProductControllerTest.cls
        │   ├── OrderConfirmationService.cls
        │   └── OrderConfirmationServiceTest.cls
        ├── lwc/
        │   ├── availableProducts/
        │   ├── orderProducts/
        │   └── orderManagement/
        └── flexipages/
```

## Setup

### Prerequisites

- Salesforce Developer Edition org
- Salesforce CLI
- Node.js and npm

### Install dependencies

Clone the repository and navigate to the project directory:

```bash
git clone https://github.com/imreszabo2018/salesforce-order-management.git
cd salesforce-order-management
npm install
```

### Authenticate with Salesforce

```bash
sf org login web --alias SalesforceDev
```

### Deploy to Salesforce

```bash
sf project deploy start --source-dir force-app --target-org SalesforceDev
```

## External Integration

The Order Confirmation service sends a JSON payload to an external endpoint using HTTP POST.

The payload contains:

- `accountNumber`
- `orderNumber`
- `type`
- `status`
- `orderProducts`
  - `name`
  - `code`
  - `unitPrice`
  - `quantity`

The current implementation uses a RequestCatcher endpoint for integration testing. Replace it with the appropriate external service endpoint before using the application in production.

## Testing

### Apex Tests

Run all local Apex tests with code coverage:

```bash
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --target-org SalesforceDev
```

### Lightning Web Component Tests

Run the LWC Jest tests with coverage:

```bash
npm run test:unit -- --coverage
```

## Test Results

The current implementation achieves the following results:

### Apex

| Class | Code Coverage |
|---|---:|
| OrderProductController | 85% |
| OrderConfirmationService | 89% |
| Org-wide coverage | 81% |

- 17 Apex tests passed.
- 100% test pass rate.

### Lightning Web Components

| Component | Line Coverage |
|---|---:|
| availableProducts | 97.61% |
| orderManagement | 100% |
| orderProducts | 100% |
| Overall | 98.82% |

- 16 LWC tests passed.
- 100% test pass rate.

## Notes

- The application uses the Salesforce Standard Price Book for the current implementation.
- The `Activation_Status__c` custom field on Order Item tracks activation status.
- The external integration endpoint is intended for testing and should be replaced before production deployment.

## Author

Developed as a Salesforce Order Management project demonstrating Apex development, Lightning Web Components, external API integration, and automated testing.

## Demo Video

A video demonstration of the Salesforce Order Management solution, covering the main features and acceptance criteria, is available here:

[Watch the Salesforce Order Management Demo](https://szi89.hu/docs/salesforceshowcase.m4v)