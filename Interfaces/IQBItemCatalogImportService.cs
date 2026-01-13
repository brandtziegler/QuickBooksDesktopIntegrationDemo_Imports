

using QBIntegrationDemo.DTOs;

namespace QBIntegrationDemo.Services
{
    public interface IQBItemCatalogImportService
    {
        Task<int> BulkInsertServiceItemsAsync(Guid runId, IEnumerable<CatalogItemDto> items, CancellationToken ct = default);
    }
}