using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace ChildTreatment.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class ShopPlacements : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "ShopPlacements",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    FamilyId = table.Column<Guid>(type: "uuid", nullable: false),
                    ChildId = table.Column<Guid>(type: "uuid", nullable: false),
                    Thing = table.Column<int>(type: "integer", nullable: false),
                    Spot = table.Column<string>(type: "text", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ShopPlacements", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ShopPlacements_Families_FamilyId",
                        column: x => x.FamilyId,
                        principalTable: "Families",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_ShopPlacements_ChildId_Thing",
                table: "ShopPlacements",
                columns: new[] { "ChildId", "Thing" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_ShopPlacements_FamilyId",
                table: "ShopPlacements",
                column: "FamilyId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "ShopPlacements");
        }
    }
}
