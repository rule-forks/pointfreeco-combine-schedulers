Same(
    make: { random in Plan(&random) },
    show: { plan in plan.text },
    operations: [("play", { plan in plan.played() })]
).run()
