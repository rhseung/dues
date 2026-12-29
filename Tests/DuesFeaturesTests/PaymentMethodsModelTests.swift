import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Testing

@MainActor @Suite struct PaymentMethodsModelTests {
    private func added(_ names: String..., in workspace: Workspace) throws -> PaymentMethodsModel {
        let methods = PaymentMethodsModel(in: workspace)
        for name in names {
            let id = UUID()
            methods.add(id, name: "새 결제 수단")
            #expect(methods.startNaming(id))
            methods.form?.name = name
        }
        methods.commit()
        return methods
    }

    @Test func aNewCardIsChosenAndNamed() throws {
        let workspace = try makeWorkspace()
        let methods = try added("현대", "국민", in: workspace)
        #expect(workspace.library.paymentMethods.map(\.name) == ["현대", "국민"])
        #expect(workspace.library.paymentMethods.map(\.order) == [1, 2])
        #expect(methods.current?.name == "국민")
    }

    @Test func anEmptyNameKeepsTheSavedOne() throws {
        let workspace = try makeWorkspace()
        let methods = try added("현대", in: workspace)
        methods.form?.name = " "
        methods.form?.typedLast4 = "1234-5678"
        #expect(methods.form?.name == " ")
        #expect(methods.current?.name == "현대")
        #expect(methods.current?.last4 == "5678")
        #expect(workspace.library.paymentMethods.first?.last4 == nil)
        methods.commit()
        #expect(workspace.library.paymentMethods.first?.name == "현대")
        #expect(workspace.library.paymentMethods.first?.last4 == "5678")
    }

    @Test func choosingAnotherCardSavesAndCancelsNaming() throws {
        let workspace = try makeWorkspace()
        let methods = try added("현대", "국민", in: workspace)
        let first = try #require(workspace.library.paymentMethods.first)
        methods.form?.name = "국민 체크"
        methods.select(first.id)
        #expect(workspace.library.paymentMethods.last?.name == "국민 체크")
        #expect(methods.current == first)
        #expect(!methods.startNaming(try #require(methods.methods.last).id))
    }

    @Test func removingChoosesTheCardBefore() throws {
        let workspace = try makeWorkspace()
        let methods = try added("가", "나", "다", in: workspace)
        methods.remove(methods.methods[1].id)
        #expect(methods.current?.name == "가")
        methods.remove(methods.methods[0].id)
        #expect(methods.current?.name == "다")
        methods.remove(methods.methods[0].id)
        #expect(methods.current == nil && methods.form == nil)
    }

    @Test func totalsCountOnlyRunningSubscriptions() throws {
        let workspace = try makeWorkspace()
        let methods = try added("현대", in: workspace)
        let card = try #require(methods.current).id
        #expect(methods.monthlyTotal(card) == nil)
        for name in ["Netflix", "Spotify"] {
            var input = try draft(name)
            input.paymentMethodID = card
            workspace.perform { try $0.add(input) }
        }
        let spotify = try #require(workspace.library.subscriptions.last).id
        workspace.perform { try $0.setStatus(spotify, to: .canceled(on: workspace.today)) }
        #expect(methods.subscriptions(card).count == 2)
        #expect(methods.running(card).map(\.name) == ["Netflix"])
        #expect(methods.monthlyTotal(card) == won(17_000))
    }
}
